import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../helpers/di.dart';
import '../../../constants/app_sizes.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../model/commerce.dart';
import '../repository/commerce_repository.dart';

class CertificatePdfScreen extends StatefulWidget {
  const CertificatePdfScreen({super.key, required this.certificate});
  final RemoteCertificate certificate;

  @override
  State<CertificatePdfScreen> createState() => _CertificatePdfScreenState();
}

class _CertificatePdfScreenState extends State<CertificatePdfScreen> {
  PdfControllerPinch? _controller;
  Uint8List? _bytes;
  CancelToken? _cancel;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool renew = false}) async {
    _cancel?.cancel();
    final cancellation = CancelToken();
    _cancel = cancellation;
    _controller?.dispose();
    setState(() {
      _controller = null;
      _bytes = null;
      _error = null;
    });
    try {
      final repo = locator<CommerceRepository>();
      final certificate = renew
          ? await repo.claim(widget.certificate.courseId)
          : widget.certificate;
      if (!mounted || cancellation.isCancelled) return;
      final bytes = await repo.pdf(certificate, cancellation);
      if (!mounted || cancellation.isCancelled) return;
      final document = await PdfDocument.openData(bytes);
      if (!mounted || cancellation.isCancelled) {
        await document.close();
        return;
      }
      setState(() {
        _bytes = bytes;
        _controller = PdfControllerPinch(document: Future.value(document));
      });
    } on ApiException catch (error) {
      if (!mounted || _cancel != cancellation) return;
      if (!renew && error.statusCode == 401) {
        await _load(renew: true);
      } else {
        setState(() => _error = ApiFeedback.message(error));
      }
    } on Object {
      if (mounted && _cancel == cancellation) {
        setState(
          () => _error = 'Unable to open certificate PDF. Please try again.',
        );
      }
    }
  }

  Future<void> _save() async {
    final bytes = _bytes;
    if (_saving || bytes == null) return;
    setState(() => _saving = true);
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save certificate',
        fileName: 'learnora-certificate.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: bytes,
      );
      if (mounted && path != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Certificate saved.')));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to save certificate. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _cancel?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Certificate PDF')),
    bottomNavigationBar: _bytes == null || _error != null
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              child: CustomButton(
                title: 'Save PDF',
                icon: Icons.download_outlined,
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ),
          ),
    body: _error != null
        ? Padding(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: StatusBanner(
              title: _error!,
              tone: StatusTone.error,
              actionLabel: 'Retry PDF',
              onAction: () => _load(renew: true),
            ),
          )
        : _controller == null
        ? const Center(child: CircularProgressIndicator())
        : PdfViewPinch(
            controller: _controller!,
            onDocumentError: (_) {
              if (mounted) {
                setState(() => _error = 'Unable to render this certificate.');
              }
            },
          ),
  );
}
