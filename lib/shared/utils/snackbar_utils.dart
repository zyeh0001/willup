import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Creates a SnackBar with swipe-down-to-dismiss functionality
///
/// [message] - The text message to display
/// [duration] - How long to show the snackbar (default: 2 seconds)
/// [action] - Optional action button (e.g., "Undo")
/// [onActionPressed] - Callback when action button is pressed
SnackBar createSnackBar(
  String message, {
  Duration duration = const Duration(seconds: 2),
  String? action,
  VoidCallback? onActionPressed,
}) {
  return SnackBar(
    content: Text(
      message,
      style: const TextStyle(color: AppColorsNew.white),
    ),
    duration: duration,
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColorsNew.surface200,
    dismissDirection: DismissDirection.down,
    margin: EdgeInsets.symmetric(
      horizontal: AppTokens.s4,
      vertical: AppTokens.s2,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.rMd),
    ),
    action: action != null && onActionPressed != null
        ? SnackBarAction(
            label: action,
            textColor: AppColorsNew.brand,
            onPressed: onActionPressed,
          )
        : null,
  );
}

/// Displays a snackbar immediately, replacing any currently visible snackbar to
/// avoid queueing. If the same message repeats within [dedupInterval], it is
/// ignored. Set [dedupInterval] to Duration.zero to disable deduping.
void showReplacingSnackBar(
  BuildContext context,
  SnackBar snackBar, {
  Duration dedupInterval = const Duration(milliseconds: 500),
  String? dedupKey,
}) {
  if (!context.mounted) {
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  final String key = dedupKey ?? _extractKey(snackBar);
  final DateTime now = DateTime.now();

  if (_lastKey != null &&
      _lastKey == key &&
      dedupInterval > Duration.zero &&
      _lastShown != null &&
      now.difference(_lastShown!) < dedupInterval) {
    return;
  }

  _lastKey = key;
  _lastShown = now;

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(snackBar);
}

String _extractKey(SnackBar snackBar) {
  final Widget content = snackBar.content;
  if (content is Text) {
    return content.data ?? content.toStringShort();
  }
  return content.toStringShort();
}

/// Convenience function to show a snackbar with a simple message
///
/// Shows a floating snackbar that can be dismissed by swiping down.
///
/// [context] - BuildContext for the snackbar
/// [message] - The text message to display
/// [duration] - How long to show the snackbar (default: 2 seconds)
/// [action] - Optional action button (e.g., "Undo")
/// [onActionPressed] - Callback when action button is pressed
void showSnackBar(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 2),
  String? action,
  VoidCallback? onActionPressed,
}) {
  showReplacingSnackBar(
    context,
    createSnackBar(
      message,
      duration: duration,
      action: action,
      onActionPressed: onActionPressed,
    ),
  );
}

String? _lastKey;
DateTime? _lastShown;
