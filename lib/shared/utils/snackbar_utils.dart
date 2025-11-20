import 'package:flutter/material.dart';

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

String? _lastKey;
DateTime? _lastShown;
