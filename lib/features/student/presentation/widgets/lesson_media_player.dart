import 'dart:async';
import 'dart:math';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../../../../common_widgets/status_banner.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../../../networks/exception_handler/api_exception.dart';
import '../../../../networks/exception_handler/api_feedback.dart';
import '../../model/lesson_progress.dart';

typedef CheckpointCallback =
    Future<void> Function(int seconds, {required bool completed});

class LessonMediaPlayer extends StatefulWidget {
  const LessonMediaPlayer({
    super.key,
    this.playback,
    this.localFile,
    this.localExpiresAt,
    required this.isAudio,
    required this.resumeSeconds,
    required this.renew,
    required this.onCheckpoint,
    this.onNotes,
  });

  final LessonPlayback? playback;
  final File? localFile;
  final DateTime? localExpiresAt;
  final bool isAudio;
  final int resumeSeconds;
  final Future<LessonPlayback> Function() renew;
  final CheckpointCallback onCheckpoint;
  final Future<void> Function(int seconds)? onNotes;

  @override
  State<LessonMediaPlayer> createState() => _LessonMediaPlayerState();
}

class _LessonMediaPlayerState extends State<LessonMediaPlayer>
    with WidgetsBindingObserver {
  VideoPlayerController? _video;
  AudioPlayer? _audio;
  StreamSubscription<PlayerException>? _audioErrors;
  Timer? _ticker;
  LessonPlayback? _metadata;
  Duration _position = Duration.zero, _duration = Duration.zero;
  DateTime? _lastCheckpoint;
  int? _lastSaved;
  bool _loading = true, _playing = false, _buffering = false, _ended = false;
  bool _preferAdaptive = true;
  bool _recovering = false,
      _retried = false,
      _closing = false,
      _seeking = false;
  String? _error;
  bool _openingNotes = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _metadata = widget.playback;
    _position = Duration(seconds: max(0, widget.resumeSeconds));
    _prepare();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  Future<void> _disposeControllers() async {
    await _audioErrors?.cancel();
    _audioErrors = null;
    final video = _video;
    final audio = _audio;
    _video = null;
    _audio = null;
    await video?.dispose();
    await audio?.dispose();
  }

  bool get _localExpired =>
      widget.localFile != null &&
      widget.localExpiresAt?.isAfter(DateTime.now()) == false;

  void _showExpired() {
    if (mounted) {
      setState(() {
        _loading = false;
        _playing = false;
        _error =
            'Offline access has expired. Reopen this lesson online and download it again.';
      });
    }
  }

  Future<void> _prepare({bool refresh = false, bool autoplay = false}) async {
    if (_closing || _recovering) return;
    if (_localExpired) {
      _showExpired();
      return;
    }
    _recovering = true;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      await _disposeControllers();
      final local = widget.localFile;
      if (local == null && (refresh || _metadata?.isExpiring != false)) {
        _metadata = await widget.renew();
      }
      if (_closing) return;
      final uri =
          local?.uri ??
          _metadata!.mediaUri(adaptive: !widget.isAudio && _preferAdaptive);
      if (widget.isAudio) {
        final audio = AudioPlayer();
        _audio = audio;
        _audioErrors = audio.errorStream.listen((_) => _failure());
        _duration =
            (local != null
                ? await audio.setFilePath(local.path)
                : await audio.setUrl(uri.toString())) ??
            Duration(seconds: _metadata?.durationSeconds ?? 0);
        if (_closing) return;
        await audio.seek(_clampedPosition());
      } else {
        final hls =
            local == null &&
            _preferAdaptive &&
            _metadata?.hlsUrl?.trim().isNotEmpty == true;
        final video = local != null
            ? VideoPlayerController.file(local)
            : VideoPlayerController.networkUrl(
                uri,
                formatHint: hls ? VideoFormat.hls : null,
              );
        _video = video;
        await video.initialize();
        if (_closing) return;
        _duration = video.value.duration;
        await video.seekTo(_clampedPosition());
      }
      if (_closing) return;
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
      if (autoplay) _start();
    } on ApiException catch (error) {
      if (mounted && !_closing) {
        setState(() {
          _loading = false;
          _error = ApiFeedback.message(error);
        });
      }
    } on Object {
      if (mounted && !_closing) {
        setState(() {
          _loading = false;
          _error = widget.localFile != null
              ? 'Unable to open the saved file. Remove it and download again if the problem persists.'
              : 'Unable to open this media. Check your connection and retry.';
        });
      }
    } finally {
      _recovering = false;
    }
    // One automatic refresh after a failed initialization; avoid endless loops.
    if (widget.localFile == null &&
        _error != null &&
        !_retried &&
        !_closing &&
        !refresh) {
      _retried = true;
      _preferAdaptive = false;
      await _prepare(refresh: true, autoplay: autoplay);
    }
  }

  Duration _clampedPosition() {
    if (_duration <= Duration.zero) return Duration.zero;
    return Duration(
      milliseconds: _position.inMilliseconds
          .clamp(0, _duration.inMilliseconds)
          .toInt(),
    );
  }

  void _tick() {
    if (_closing || _loading || _recovering || _error != null || _seeking) {
      return;
    }
    if (_localExpired) {
      _showExpired();
      unawaited(_pause());
      return;
    }
    final video = _video;
    final audio = _audio;
    if (video == null && audio == null) return;
    if (video?.value.hasError == true) {
      _failure();
      return;
    }
    final previousPlaying = _playing;
    final position = video?.value.position ?? audio!.position;
    final duration = video?.value.duration ?? audio?.duration ?? _duration;
    final playing = video?.value.isPlaying ?? audio!.playing;
    final buffering =
        video?.value.isBuffering ??
        (audio?.processingState == ProcessingState.buffering ||
            audio?.processingState == ProcessingState.loading);
    final completed =
        video?.value.isCompleted ??
        audio!.processingState == ProcessingState.completed;
    if (!mounted) return;
    setState(() {
      _position = position;
      _duration = duration;
      _playing = playing && !completed;
      _buffering = buffering;
    });
    if (completed && !_ended && duration > Duration.zero) {
      _ended = true;
      _checkpoint(completed: true, force: true);
    } else if (previousPlaying && !_playing) {
      _checkpoint(force: true);
    } else if (_playing &&
        (_lastCheckpoint == null ||
            DateTime.now().difference(_lastCheckpoint!) >=
                const Duration(seconds: 12))) {
      _checkpoint();
    }
  }

  void _checkpoint({bool completed = false, bool force = false}) {
    if (_position <= Duration.zero && !completed && _lastSaved == null) return;
    final seconds = _position.inSeconds;
    if (!completed && _lastSaved == seconds) return;
    if (!force &&
        _lastCheckpoint != null &&
        DateTime.now().difference(_lastCheckpoint!) <
            const Duration(seconds: 12)) {
      return;
    }
    _lastSaved = seconds;
    _lastCheckpoint = DateTime.now();
    unawaited(widget.onCheckpoint(seconds, completed: completed || _ended));
  }

  Future<void> _failure() async {
    if (_closing || _recovering || _error != null) return;
    _checkpoint(force: true);
    if (widget.localFile == null && !_retried) {
      _retried = true;
      _preferAdaptive = false;
      await _prepare(refresh: true, autoplay: _playing);
      return;
    }
    if (mounted) {
      setState(() {
        _playing = false;
        _error = widget.localFile != null
            ? 'Saved playback interrupted. Retry or download the file again.'
            : 'Playback interrupted. Retry to reconnect at your saved position.';
      });
    }
  }

  Future<void> _start() async {
    if (_localExpired) {
      _showExpired();
      return;
    }
    if (widget.localFile == null &&
        _metadata?.isExpiring == true &&
        !_recovering) {
      await _prepare(refresh: true, autoplay: true);
      return;
    }
    try {
      if (_ended) {
        _ended = false;
        await _seek(Duration.zero);
      }
      if (_audio != null) {
        unawaited(
          _audio!.play().catchError((Object _) {
            unawaited(_failure());
          }),
        );
      } else {
        await _video?.play();
      }
    } on Object {
      await _failure();
    }
  }

  Future<void> _pause() async {
    try {
      await _video?.pause();
      await _audio?.pause();
      _position = _video?.value.position ?? _audio?.position ?? _position;
      _checkpoint(force: true);
    } on Object {
      /* platform already released */
    }
  }

  Future<void> _seek(Duration value) async {
    _seeking = true;
    try {
      await _video?.seekTo(value);
      await _audio?.seek(value);
      if (mounted) setState(() => _position = value);
      _checkpoint(force: true);
    } on Object {
      await _failure();
    } finally {
      _seeking = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_pause());
  }

  @override
  void dispose() {
    _closing = true;
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _position = _video?.value.position ?? _audio?.position ?? _position;
    if (!_loading && _error == null) _checkpoint(force: true);
    unawaited(_disposeControllers());
    super.dispose();
  }

  String _time(Duration value) {
    final seconds = max(0, value.inSeconds);
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    final total = max(1, _duration.inMilliseconds);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.cardRadius),
      child: ColoredBox(
        color: AppColors.playerBackground,
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: widget.isAudio ? 2.5 : 16 / 9,
              child: Center(
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : _error != null
                    ? const Icon(
                        Icons.error_outline,
                        color: Colors.white,
                        size: 48,
                      )
                    : video != null && video.value.isInitialized
                    ? AspectRatio(
                        aspectRatio: video.value.aspectRatio > 0
                            ? video.value.aspectRatio
                            : 16 / 9,
                        child: VideoPlayer(video),
                      )
                    : const Icon(
                        Icons.headphones,
                        color: Colors.white,
                        size: 64,
                      ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(AppSizes.md),
                child: StatusBanner(
                  title: _error!,
                  tone: StatusTone.error,
                  actionLabel: 'Retry playback',
                  onAction: () {
                    _retried = false;
                    _prepare(refresh: true);
                  },
                ),
              ),
            if (!_loading && _error == null) ...[
              Slider(
                value: _position.inMilliseconds.clamp(0, total).toDouble(),
                max: total.toDouble(),
                onChangeStart: (_) => _seeking = true,
                onChanged: (value) => setState(
                  () => _position = Duration(milliseconds: value.round()),
                ),
                onChangeEnd: (value) =>
                    _seek(Duration(milliseconds: value.round())),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _time(_position),
                      style: TextFontStyle.caption.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _time(_duration),
                      style: TextFontStyle.caption.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Back 10 seconds',
                    color: Colors.white,
                    onPressed: () => _seek(
                      Duration(seconds: max(0, _position.inSeconds - 10)),
                    ),
                    icon: const Icon(Icons.replay_10),
                  ),
                  IconButton(
                    tooltip: _playing ? 'Pause' : 'Play',
                    color: Colors.white,
                    iconSize: 44,
                    onPressed: _playing ? _pause : _start,
                    icon: Icon(
                      _playing
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Forward 10 seconds',
                    color: Colors.white,
                    onPressed: () => _seek(
                      Duration(
                        seconds: min(
                          _duration.inSeconds,
                          _position.inSeconds + 10,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.forward_10),
                  ),
                ],
              ),
              if (widget.onNotes != null)
                TextButton.icon(
                  onPressed: _openingNotes || _seeking
                      ? null
                      : () async {
                          setState(() => _openingNotes = true);
                          try {
                            await _pause();
                            if (mounted) {
                              await widget.onNotes!(_position.inSeconds);
                            }
                          } finally {
                            if (mounted) setState(() => _openingNotes = false);
                          }
                        },
                  icon: const Icon(
                    Icons.note_alt_outlined,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Lesson notes',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              if (_buffering)
                const LinearProgressIndicator(
                  semanticsLabel: 'Buffering media',
                ),
            ],
            const SizedBox(height: AppSizes.sm),
          ],
        ),
      ),
    );
  }
}
