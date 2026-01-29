import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Shared confirmation dialog for destructive or important actions
/// Also supports informational dialogs with a single button
///
/// Uses design tokens for consistent styling:
/// - 12px border radius
/// - 1px border with borderDefault color
/// - 0 elevation
/// - Token-based spacing and colors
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
      backgroundColor: AppColorsNew.surface75,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppTokens.radiusModal,
        side: const BorderSide(
          color: AppColorsNew.borderDefault,
          width: AppTokens.borderWidth,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontXl,
          fontWeight: FontWeight.w500,
        ),
      ),
      titlePadding: EdgeInsets.fromLTRB(
        AppTokens.s6,
        AppTokens.s5,
        AppTokens.s6,
        AppTokens.s3,
      ),
      contentPadding: EdgeInsets.fromLTRB(
        AppTokens.s6,
        0,
        AppTokens.s6,
        AppTokens.s2,
      ),
      actionsPadding: EdgeInsets.fromLTRB(
        AppTokens.s6,
        AppTokens.s4,
        AppTokens.s6,
        AppTokens.s4,
      ),
      content:
          content ??
          Text(
            message!,
            style: const TextStyle(
              color: AppColorsNew.foregroundLight,
              fontSize: AppTokens.fontBase,
            ),
          ),
      actions: [
        if (showCancelButton)
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColorsNew.foregroundLight,
            ),
            child: Text(cancelText),
          ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: AppColorsNew.destructive,
                  foregroundColor: AppColorsNew.white,
                )
              : null,
          child: Text(confirmText),
        ),
      ],
    ),
  );
}
