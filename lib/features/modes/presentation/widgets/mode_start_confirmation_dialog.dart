import 'dart:async';
import 'package:flutter/material.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_display_formatter.dart';
import 'package:willup/shared/app_strings.dart';

enum ModeConfirmationType { quickStart, schedule }

class ModeStartConfirmationDialog extends StatelessWidget {
  const ModeStartConfirmationDialog({
    super.key,
    required this.mode,
    required this.type,
  });

  final Mode mode;
  final ModeConfirmationType type;

  static Future<bool?> show({
    required BuildContext context,
    required Mode mode,
    required ModeConfirmationType type,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ModeStartConfirmationDialog(mode: mode, type: type),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durationText = formatModeDuration(mode.duration);
    final title = AppStrings.modeStartTitle(mode.name);
    final body = AppStrings.modeStartBody(durationText, mode.strictMode);
    final cancelLabel = type == ModeConfirmationType.quickStart
        ? AppStrings.cancel
        : AppStrings.skipThisTime;

    return AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(AppStrings.start),
        ),
      ],
    );
  }
}
