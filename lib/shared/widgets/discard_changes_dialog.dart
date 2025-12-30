import 'package:flutter/material.dart';

/// Shared dialog for confirming discard of unsaved changes
///
/// Returns true if user confirmed discard, false if cancelled, null if dismissed
Future<bool?> showDiscardChangesDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Discard Changes'),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      content: const Text('Are you sure you want to discard all changes?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFE57373), // Soft red
          ),
          child: const Text('Discard'),
        ),
      ],
    ),
  );
}
