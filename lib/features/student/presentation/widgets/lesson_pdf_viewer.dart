import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../../../common_widgets/custom_button.dart';
import '../../../../common_widgets/status_banner.dart';
import '../../../../constants/app_sizes.dart';
import '../../model/lesson_progress.dart';

class LessonPdfViewer extends StatefulWidget {
  const LessonPdfViewer({
    super.key,
    required this.playback,
    required this.renew,
    required this.onRead,
  });
  final LessonPlayback playback;
  final Future<LessonPlayback> Function() renew;
  final VoidCallback? onRead;

  @override
  State<LessonPdfViewer> createState() => _LessonPdfViewerState();
}

class _LessonPdfViewerState extends State<LessonPdfViewer> {
  static const _maxBytes = 30 * 1024 * 1024;
  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  CancelToken? _cancel;
  PdfControllerPinch? _controller;
  late LessonPlayback _metadata;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _metadata = widget.playback;
    _load();
  }

  Future<void> _load({bool renew = false}) async {
    _cancel?.cancel();
    final cancel = CancelToken();
    _cancel = cancel;
    _controller?.dispose();
    _controller = null;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      if (renew || _metadata.isExpiring) _metadata = await widget.renew();
      if (!mounted || cancel.isCancelled) return;
      final response = await _dio.get<List<int>>(
        _metadata.mediaUri().toString(),
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
        ),
        cancelToken: cancel,
        onReceiveProgress: (received, total) {
          if (received > _maxBytes || total > _maxBytes) {
            cancel.cancel('PDF exceeds size limit');
          }
        },
      );
      final bytes = response.data;
      if (bytes == null ||
          bytes.length < 5 ||
          bytes.length > _maxBytes ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        throw const FormatException('Invalid document');
      }
      if (!mounted || cancel.isCancelled) return;
      final document = await PdfDocument.openData(Uint8List.fromList(bytes));
      if (!mounted || cancel.isCancelled) {
        await document.close();
        return;
      }
      setState(() {
        _controller = PdfControllerPinch(document: Future.value(document));
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted || _cancel != cancel) return;
      if (error.response?.statusCode == 401 && !renew) {
        await _load(renew: true);
      } else {
        setState(() {
          _loading = false;
          _error = cancel.isCancelled
              ? 'This PDF is too large to open here.'
              : 'Could not load the PDF. Please retry.';
        });
      }
    } on Object {
      if (mounted && _cancel == cancel) {
        setState(() {
          _loading = false;
          _error = 'Unable to open the PDF. Please retry.';
        });
      }
    }
  }

  @override
  void dispose() {
    _cancel?.cancel();
    _controller?.dispose();
    _dio.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return StatusBanner(
        title: _error!,
        tone: StatusTone.error,
        actionLabel: 'Retry PDF',
        onAction: () => _load(renew: true),
      );
    }
    if (_loading || _controller == null) {
      return const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 500,
          child: PdfViewPinch(
            controller: _controller!,
            onDocumentError: (_) {
              if (mounted) {
                setState(() => _error = 'Unable to render this document.');
              }
            },
          ),
        ),
        if (widget.onRead != null) ...[
          const SizedBox(height: AppSizes.md),
          CustomButton(
            title: 'Done reading',
            variant: CustomButtonVariant.secondary,
            onPressed: widget.onRead,
          ),
        ],
      ],
    );
  }
}
