import 'package:flutter/material.dart';

/// A route-local draft is not durable storage. Protect it from accidental back
/// gestures, but never prevent deliberate navigation on sign-out/session revoke.
class UnsavedDraftGuard extends StatefulWidget {
  const UnsavedDraftGuard({
    super.key,
    required this.isDirty,
    required this.child,
    this.changes,
    this.description =
        'Your changes are only held on this page and will be lost.',
  });
  final bool Function() isDirty;
  final Listenable? changes;
  final Widget child;
  final String description;

  @override
  State<UnsavedDraftGuard> createState() => _UnsavedDraftGuardState();
}

class _UnsavedDraftGuardState extends State<UnsavedDraftGuard> {
  bool _dialogOpen = false;

  Future<void> _confirmExit(bool didPop) async {
    if (didPop || _dialogOpen || !widget.isDirty()) return;
    _dialogOpen = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        content: Text(widget.description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _dialogOpen = false;
    if (discard == true) {
      // A deliberate pop does not re-enter the maybePop guard.
      Navigator.of(context).pop();
    }
  }

  Widget _buildGuard(Widget child) => PopScope<Object?>(
    canPop: !widget.isDirty(),
    onPopInvokedWithResult: (didPop, _) => _confirmExit(didPop),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final changes = widget.changes;
    return changes == null
        ? _buildGuard(widget.child)
        : ListenableBuilder(
            listenable: changes,
            builder: (_, child) => _buildGuard(child!),
            child: widget.child,
          );
  }
}
