import 'package:flutter/material.dart';
import '../../../../common_widgets/custom_text_field.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';

Future<void> reviewAdminAction(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmText,
  bool destructive = false,
}) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _AdminConfirmationDialog(
      title: title,
      message: message,
      confirmText: confirmText,
      destructive: destructive,
    ),
  );
}

class _AdminConfirmationDialog extends StatefulWidget {
  const _AdminConfirmationDialog({
    required this.title,
    required this.message,
    this.confirmText,
    required this.destructive,
  });
  final String title, message;
  final String? confirmText;
  final bool destructive;
  @override
  State<_AdminConfirmationDialog> createState() =>
      _AdminConfirmationDialogState();
}

class _AdminConfirmationDialogState extends State<_AdminConfirmationDialog> {
  String _typed = '';
  bool _reviewed = false;
  @override
  Widget build(BuildContext context) {
    final enabled =
        widget.confirmText == null || _typed.trim() == widget.confirmText;
    return AlertDialog(
      title: Text(_reviewed ? 'Draft reviewed' : widget.title),
      content: SingleChildScrollView(
        child: _reviewed
            ? const Text(
                'No server request was made. The account or course is unchanged.',
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.message),
                  const SizedBox(height: AppSizes.md),
                  const Text(
                    'This is a review-only UI. The real operation is not connected.',
                  ),
                  if (widget.confirmText != null) ...[
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Type ${widget.confirmText} to review',
                      onChanged: (value) => setState(() => _typed = value),
                    ),
                  ],
                ],
              ),
      ),
      actions: _reviewed
          ? [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ]
          : [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: widget.destructive
                      ? AppColors.error
                      : AppColors.adminAccent,
                ),
                onPressed: enabled
                    ? () => setState(() => _reviewed = true)
                    : null,
                child: const Text('Confirm preview'),
              ),
            ],
    );
  }
}
