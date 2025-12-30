import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/shared/app_strings.dart';

String formatModeDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours > 0) {
    final buffer = StringBuffer('${hours}h');
    if (minutes > 0) {
      buffer.write(' ${minutes}m');
    }
    return buffer.toString();
  }
  return '$minutes min';
}

String buildModeConfirmationBody(Mode mode) => AppStrings.modeStartBody(
  formatModeDuration(mode.duration),
  mode.strictMode,
);

String modeReminderTitle(Mode mode) =>
    mode.name.isEmpty ? AppStrings.modeReminderFallbackTitle : mode.name;
