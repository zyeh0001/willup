import 'package:flutter/material.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_display_formatter.dart';
import 'package:willup/shared/app_strings.dart';

enum ModeConfirmationVariant {
  quickStart,
  schedule,
  conflictNonStrict,
  conflictStrict,
}

class ModeStartConfirmationDialog extends StatelessWidget {
  const ModeStartConfirmationDialog({
    super.key,
    required this.mode,
    required this.variant,
    this.activeModeName,
  });

  final Mode mode;
  final ModeConfirmationVariant variant;
  final String? activeModeName;

  static Future<bool?> show({
    required BuildContext context,
    required Mode mode,
    required ModeConfirmationVariant variant,
    String? activeModeName,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ModeStartConfirmationDialog(
        mode: mode,
        variant: variant,
        activeModeName: activeModeName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool conflictNonStrict =
        variant == ModeConfirmationVariant.conflictNonStrict;
    final bool conflictStrict =
        variant == ModeConfirmationVariant.conflictStrict;

    final durationText = formatModeDuration(mode.duration);
    final title = _title(conflictNonStrict, conflictStrict);
    final body = _body(durationText, conflictNonStrict, conflictStrict);

    return AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        if (!conflictStrict)
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(_secondaryLabel(conflictNonStrict)),
          ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(_primaryLabel(conflictNonStrict, conflictStrict)),
        ),
      ],
    );
  }

  String _title(bool conflictNonStrict, bool conflictStrict) {
    if (conflictStrict) {
      return AppStrings.conflictStrictTitle;
    }
    if (conflictNonStrict) {
      return AppStrings.conflictRunningTitle;
    }
    return AppStrings.modeStartTitle(mode.name);
  }

  String _body(
    String durationText,
    bool conflictNonStrict,
    bool conflictStrict,
  ) {
    if (conflictStrict) {
      return AppStrings.conflictStrictBody;
    }
    if (conflictNonStrict) {
      return AppStrings.conflictRunningWithNames(
        scheduledModeName: mode.name,
        activeModeName: activeModeName,
      );
    }
    return AppStrings.modeStartBody(durationText, mode.strictMode);
  }

  String _primaryLabel(bool conflictNonStrict, bool conflictStrict) {
    if (conflictStrict) {
      return AppStrings.ok;
    }
    if (conflictNonStrict) {
      return AppStrings.switchMode;
    }
    return AppStrings.start;
  }

  String _secondaryLabel(bool conflictNonStrict) {
    if (variant == ModeConfirmationVariant.quickStart) {
      return AppStrings.cancel;
    }
    if (conflictNonStrict) {
      return AppStrings.skipThisTime;
    }
    return AppStrings.skipThisTime;
  }
}
