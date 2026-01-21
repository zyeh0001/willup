import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_display_formatter.dart';
import 'package:willup/shared/app_strings.dart';
import 'package:willup/shared/widgets/confirmation_dialog.dart';

enum ModeConfirmationVariant {
  quickStart,
  schedule,
  conflictNonStrict,
  conflictStrict,
}

/// Helper class for showing mode start confirmation dialogs
/// Now uses the shared confirmation dialog underneath
class ModeStartConfirmationDialog {
  static Future<bool?> show({
    required BuildContext context,
    required Mode mode,
    required ModeConfirmationVariant variant,
    String? activeModeName,
  }) {
    final bool conflictNonStrict =
        variant == ModeConfirmationVariant.conflictNonStrict;
    final bool conflictStrict =
        variant == ModeConfirmationVariant.conflictStrict;

    final durationText = formatModeDuration(mode.duration);
    final title = _getTitle(mode, conflictNonStrict, conflictStrict);

    // Build content based on variant
    final dynamic content;
    if (variant == ModeConfirmationVariant.quickStart) {
      // Build custom widget for quick start with duration, end time, and strict mode warning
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
          // Simplified strict mode warning (icon + softer colored text)
          if (mode.strictMode) ...[
            SizedBox(height: AppTokens.s2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_rounded,
                  color: AppColorsNew.destructive.withValues(
                    alpha: 0.8,
                  ), // Softer destructive red
                  size: AppTokens.iconSm,
                ),
                SizedBox(width: AppTokens.s2 / 1.33), // ~6px
                Expanded(
                  child: Text(
                    'Strict mode — cannot be paused or stopped',
                    style: TextStyle(
                      color: AppColorsNew.destructive.withValues(alpha: 0.8),
                      fontSize: AppTokens.fontSm,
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
      // Use simple text message for other variants
      content = _getBody(
        mode,
        durationText,
        conflictNonStrict,
        conflictStrict,
        activeModeName,
      );
    }

    return showConfirmationDialog(
      context: context,
      title: title,
      content: content is Widget ? content : null,
      message: content is String ? content : null,
      confirmText: _getPrimaryLabel(conflictNonStrict, conflictStrict),
      cancelText: _getSecondaryLabel(variant, conflictNonStrict),
      showCancelButton: !conflictStrict,
    );
  }

  static String _formatEndTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final minuteStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minuteStr $period';
  }

  static String _getTitle(
    Mode mode,
    bool conflictNonStrict,
    bool conflictStrict,
  ) {
    if (conflictStrict) {
      return AppStrings.conflictStrictTitle;
    }
    if (conflictNonStrict) {
      return AppStrings.conflictRunningTitle;
    }
    return AppStrings.modeStartTitle(mode.name);
  }

  static String _getBody(
    Mode mode,
    String durationText,
    bool conflictNonStrict,
    bool conflictStrict,
    String? activeModeName,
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

  static String _getPrimaryLabel(bool conflictNonStrict, bool conflictStrict) {
    if (conflictStrict) {
      return AppStrings.ok;
    }
    if (conflictNonStrict) {
      return AppStrings.switchMode;
    }
    return AppStrings.start;
  }

  static String _getSecondaryLabel(
    ModeConfirmationVariant variant,
    bool conflictNonStrict,
  ) {
    if (variant == ModeConfirmationVariant.quickStart) {
      return AppStrings.cancel;
    }
    if (conflictNonStrict) {
      return AppStrings.skipThisTime;
    }
    return AppStrings.skipThisTime;
  }
}
