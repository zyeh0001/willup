class AppStrings {
  static const String start = 'Start';
  static const String cancel = 'Cancel';
  static const String skipThisTime = 'Skip this time';
  static const String strictModeLabel = 'Strict Mode';
  static const String strictOn = 'On';
  static const String strictOff = 'Off';
  static const String modeReminderFallbackTitle = 'Mode reminder';

  static String modeStartTitle(String modeName) => 'Start "$modeName" now?';

  static String modeStartBody(String durationText, bool strictModeEnabled) =>
      'Duration: $durationText, $strictModeLabel: '
      '${strictModeEnabled ? strictOn : strictOff}';

  static String strictLabel(bool enabled) =>
      enabled ? strictOn : strictOff;
}
