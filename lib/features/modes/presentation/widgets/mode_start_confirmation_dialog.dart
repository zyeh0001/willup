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

    // For quick start, build enhanced content with duration and end time
    final Widget content;
    if (variant == ModeConfirmationVariant.quickStart) {
      final now = DateTime.now();
      final endTime = now.add(mode.duration);
      final endTimeText = _formatEndTime(endTime);

      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Combined duration and end time on one line
          Text(
            '$durationText \u2022 Ends at $endTimeText',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          // Simplified strict mode warning (icon + softer colored text, no background)
          if (mode.strictMode) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_rounded,
                  color: const Color(0xFFE57373), // Softer red
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Strict mode — cannot be paused or stopped',
                    style: TextStyle(
                      color: const Color(0xFFE57373), // Softer red
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    } else {
      final body = _body(durationText, conflictNonStrict, conflictStrict);
      content = Text(body);
    }

    return AlertDialog(
      title: Text(title),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      content: content,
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

  String _formatEndTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final minuteStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minuteStr $period';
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
