import 'package:flutter/material.dart';

/// Creates a SnackBar with standard styling and configurable duration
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
    content: Text(message),
    duration: duration,
    action: action != null && onActionPressed != null
        ? SnackBarAction(
            label: action,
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
/// Combines [createSnackBar] and [showReplacingSnackBar] for common use cases.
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
