import 'package:flutter/material.dart';

enum CustomButtonVariant { primary, secondary, text }

class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.title,
    required this.onPressed,
    this.isLoading = false,
    this.variant = CustomButtonVariant.primary,
    this.expand = true,
    this.icon,
  });

  final String title;
  final VoidCallback? onPressed;
  final bool isLoading;
  final CustomButtonVariant variant;
  final bool expand;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final callback = isLoading ? null : onPressed;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(title, textAlign: TextAlign.center)),
      ],
    );
    final button = switch (variant) {
      CustomButtonVariant.primary => FilledButton(
        onPressed: callback,
        child: child,
      ),
      CustomButtonVariant.secondary => OutlinedButton(
        onPressed: callback,
        child: child,
      ),
      CustomButtonVariant.text => TextButton(onPressed: callback, child: child),
    };
    return SizedBox(width: expand ? double.infinity : null, child: button);
  }
}
