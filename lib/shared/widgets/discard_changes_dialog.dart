import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/confirmation_dialog.dart';

/// Shared dialog for confirming discard of unsaved changes
///
/// Returns true if user confirmed discard, false if cancelled, null if dismissed
Future<bool?> showDiscardChangesDialog(BuildContext context) {
  return showConfirmationDialog(
    context: context,
    title: 'Discard Changes',
    message: 'Are you sure you want to discard all changes?',
    confirmText: 'Discard',
    isDestructive: true,
  );
}
