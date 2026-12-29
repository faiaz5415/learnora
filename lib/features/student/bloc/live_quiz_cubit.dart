import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../auth/data/session_store.dart';
import '../model/remote_assessment.dart';
import '../repository/assessment_repository.dart';

class LiveQuizState {
  const LiveQuizState({
    this.quiz,
    this.attempt,
    this.answers = const {},
    this.busy = false,
    this.saving = false,
    this.dirty = false,
    this.remaining,
    this.error,
  });
  final RemoteQuiz? quiz;
  final QuizAttempt? attempt;
  final Map<String, List<int>> answers;
  final bool busy, saving, dirty;
  final int? remaining;
  final String? error;
  bool get canAnswer => attempt?.running == true && remaining != 0 && !busy;
}

class LiveQuizCubit extends Cubit<LiveQuizState> {
  LiveQuizCubit(this._repository, this._sessions, this.quizId)
    : _sessionId = _sessions.current?.sessionId,
      super(const LiveQuizState());
  final AssessmentRepository _repository;
  final SessionStore _sessions;
  final String quizId;
  final String? _sessionId;
  RemoteQuiz? _quiz;
  QuizAttempt? _attempt;
  Map<String, List<int>> _answers = {};
  bool _busy = false, _saving = false, _dirty = false, _expiryChecked = false;
  String? _error;
  int _version = 0;
  Duration? _remainingAtSync;
  final _clock = Stopwatch();
  Timer? _ticker, _debounce;
  int? get _remaining {
    final duration = _remainingAtSync;
    if (duration == null) return null;
    final ms = (duration - _clock.elapsed).inMilliseconds;
    return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
  }

  void _publish() {
    if (isClosed) return;
    emit(
      LiveQuizState(
        quiz: _quiz,
        attempt: _attempt,
        answers: Map.unmodifiable(
          _answers.map(
            (key, value) => MapEntry(key, List<int>.unmodifiable(value)),
          ),
        ),
        busy: _busy,
        saving: _saving,
        dirty: _dirty,
        remaining: _remaining,
        error: _error,
      ),
    );
  }

  void _accept(QuizAttempt result, {bool preserveDraft = false}) {
    if (result.quizId != quizId) {
      throw const FormatException('Unexpected quiz result');
    }
    if (isClosed) return;
    _attempt = result;
    if (!preserveDraft || result.submitted) {
      _answers = result.answers.map(
        (key, value) => MapEntry(key, List<int>.of(value)),
      );
      _dirty = false;
    }
    _clock.stop();
    _clock.reset();
    _remainingAtSync = result.running ? result.serverRemaining : null;
    _expiryChecked = false;
    if (result.running) {
      _clock.start();
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } else {
      _ticker?.cancel();
      _ticker = null;
      _debounce?.cancel();
    }
  }

  void _tick() {
    _publish();
    if (_remaining == 0 && !_busy && !_saving && !_expiryChecked) {
      _expiryChecked = true;
      unawaited(checkStatus());
    }
  }

  Future<void> load() async {
    if (_busy || _saving || isClosed) return;
    _busy = true;
    _error = null;
    _publish();
    try {
      _quiz = await _repository.quiz(quizId);
      final sessionId = _sessionId;
      final saved = sessionId == null
          ? null
          : await _sessions.lastQuizAttempt(sessionId, quizId);
      if (saved != null) {
        try {
          _accept(await _repository.attempt(saved));
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
        }
      }
    } on ApiException catch (e) {
      _error = ApiFeedback.message(e);
    } on Object {
      _error = 'Unable to load the quiz. Please retry.';
    } finally {
      _busy = false;
      _publish();
    }
  }

  Future<void> start() async {
    if (_busy || _saving || _attempt?.running == true || isClosed) return;
    _busy = true;
    _error = null;
    _publish();
    try {
      final result = await _repository.start(quizId);
      _accept(result);
      final sessionId = _sessionId;
      if (sessionId != null) {
        try {
          await _sessions.rememberQuizAttempt(sessionId, quizId, result.id);
        } on Object {
          // Server still owns the current attempt.
        }
      }
    } on ApiException catch (e) {
      _error = ApiFeedback.message(e);
    } on Object {
      _error = 'Unable to start the quiz. Please retry.';
    } finally {
      _busy = false;
      _publish();
    }
  }

  void select(QuizQuestion question, int index) {
    if (!state.canAnswer ||
        _remaining == 0 ||
        index < 0 ||
        index >= question.options.length) {
      return;
    }
    final previous = _answers[question.id] ?? [];
    if (!question.isMultiple && previous.contains(index)) return;
    final result = question.isMultiple
        ? (previous.contains(index)
                ? previous.where((v) => v != index).toList()
                : [...previous, index]
            ..sort())
        : [index];
    _answers = {..._answers, question.id: result};
    _version++;
    _dirty = true;
    _error = null;
    _publish();
    _scheduleSave();
  }

  void _scheduleSave() {
    _debounce?.cancel();
    if (!_saving &&
        !_busy &&
        _dirty &&
        _remaining != 0 &&
        _attempt?.running == true &&
        !isClosed) {
      _debounce = Timer(
        const Duration(milliseconds: 350),
        () => unawaited(save()),
      );
    }
  }

  Future<void> save() => _send(submit: false);
  Future<void> submit() => _send(submit: true);

  Future<void> _send({required bool submit}) async {
    final attempt = _attempt;
    if (isClosed ||
        _busy ||
        _saving ||
        attempt == null ||
        !attempt.running ||
        _remaining == 0 ||
        (!submit && !_dirty)) {
      return;
    }
    _debounce?.cancel();
    _saving = true;
    _busy = submit;
    _error = null;
    final version = _version;
    final snapshot = _answers.map(
      (key, value) => MapEntry(key, List<int>.of(value)),
    );
    _publish();
    var success = false;
    try {
      final result = submit
          ? await _repository.submit(attempt.id, snapshot)
          : await _repository.saveAnswers(attempt.id, snapshot);
      _accept(result, preserveDraft: _version != version);
      success = true;
    } on ApiException catch (e) {
      if (e.code == 'ATTEMPT_CLOSED') {
        try {
          _accept(await _repository.attempt(attempt.id));
          success = true;
        } on ApiException catch (checkError) {
          _error = ApiFeedback.message(checkError);
        } on Object {
          _error = 'Unable to check the attempt. Please retry.';
        }
      } else {
        _error = ApiFeedback.message(e);
      }
    } on Object {
      _error = 'Unable to confirm answers. Please retry.';
    } finally {
      _busy = false;
      _saving = false;
      _publish();
      if (success) _scheduleSave();
    }
  }

  Future<void> checkStatus() async {
    final attempt = _attempt;
    if (_busy || _saving || attempt == null || isClosed) return;
    _busy = true;
    _error = null;
    _publish();
    try {
      _accept(await _repository.attempt(attempt.id), preserveDraft: _dirty);
      if (_remaining == 0) _expiryChecked = true;
    } on ApiException catch (e) {
      _error = ApiFeedback.message(e);
    } on Object {
      _error = 'Unable to check the attempt. Please retry.';
    } finally {
      _busy = false;
      _publish();
      if (_error == null) _scheduleSave();
    }
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    _debounce?.cancel();
    _clock.stop();
    return super.close();
  }
}
