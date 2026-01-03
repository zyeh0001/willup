import 'package:flutter/material.dart';

/// Shared confirmation dialog for destructive or important actions
/// Also supports informational dialogs with a single button
///
/// Returns true if user confirmed, false if cancelled, null if dismissed
///
/// Example usage:
/// ```dart
/// // Confirmation dialog
/// final confirmed = await showConfirmationDialog(
///   context: context,
///   title: 'Delete Item?',
///   message: 'This cannot be undone.',
///   confirmText: 'Delete',
///   isDestructive: true,
/// );
///
/// // Informational dialog (single button)
/// await showConfirmationDialog(
///   context: context,
///   title: 'Tips',
///   message: 'Here are some helpful tips...',
///   confirmText: 'OK',
///   showCancelButton: false,
/// );
/// ```
Future<bool?> showConfirmationDialog({
  required BuildContext context,
  required String title,
  String? message,
  Widget? content,
  required String confirmText,
  String cancelText = 'Cancel',
  bool isDestructive = false,
  bool showCancelButton = true,
}) {
  // Ensure either message or content is provided
  assert(
    message != null || content != null,
    'Either message or content must be provided',
  );

  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      content: content ?? Text(message!),
      actions: [
        if (showCancelButton)
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelText),
          ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE57373), // Soft red
                )
              : null,
          child: Text(confirmText),
        ),
      ],
    ),
  );
}
