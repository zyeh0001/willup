class AppStrings {
  static const String start = 'Start';
  static const String cancel = 'Cancel';
  static const String skipThisTime = 'Skip this time';
  static const String skipScheduledMode = 'Skip scheduled mode';
  static const String switchToScheduledMode = 'Switch to scheduled mode';
  static const String strictModeLabel = 'Strict Mode';
  static const String strictOn = 'On';
  static const String strictOff = 'Off';
  static const String ok = 'OK';
  static const String modeReminderFallbackTitle = 'Mode reminder';
  static const String conflictRunningTitle = 'Another mode is running';
  static const String conflictStrictTitle = 'Strict mode is active';
  static const String conflictStrictBody =
      'Strict mode is active and cannot be stopped right now. '
      'We will skip this scheduled start.';
  static const String switchMode = 'Switch mode';

  static String modeStartTitle(String modeName) => 'Start "$modeName" now?';

  static String modeStartBody(String durationText, bool strictModeEnabled) =>
      'Duration: $durationText, $strictModeLabel: '
      '${strictModeEnabled ? strictOn : strictOff}';

  static String strictLabel(bool enabled) =>
      enabled ? strictOn : strictOff;

  static String conflictRunningBody(String scheduledModeName) =>
      'Another mode is currently running. Switch to "$scheduledModeName"?';

  static String conflictRunningWithNames({
    required String scheduledModeName,
    String? activeModeName,
  }) {
    if (activeModeName == null || activeModeName.isEmpty) {
      return conflictRunningBody(scheduledModeName);
    }
    return '"$activeModeName" is running. Switch to "$scheduledModeName"?';
  }
}
