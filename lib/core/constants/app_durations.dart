/// Centralized duration constants for the WillUp app.
/// Use these constants instead of hardcoded values to ensure consistency.
class AppDurations {
  AppDurations._();

  // Mission timeouts
  /// Mission inactivity timeout before alarm resumes
  static const Duration missionTimeout = Duration(seconds: 30);

  /// Mission timeout in seconds (for native scheduling)
  static const int missionTimeoutSeconds = 30;

  // Camera operations
  /// Delay before disposing camera to ensure cleanup
  static const Duration cameraDisposalDelay = Duration(milliseconds: 300);

  // UI animations
  /// Duration for mission success animation
  static const Duration missionSuccessAnimation = Duration(milliseconds: 500);

  /// Duration for intermediate success overlay
  static const Duration intermediateSuccessDelay = Duration(milliseconds: 1500);

  /// Duration for UI transition animations
  static const Duration uiTransitionDuration = Duration(seconds: 2);

  /// Timer tick interval for progress tracking
  static const Duration timerTickInterval = Duration(milliseconds: 100);

  // Stream recovery
  /// Base delay for stream retry (multiplied by 2^retryCount)
  static const int streamRetryBaseMs = 100;

  /// Maximum number of stream retry attempts
  static const int maxStreamRetries = 5;

  // Wheel picker
  /// Hour cycle offset for bidirectional scrolling (10 cycles of 12 hours)
  static const int hourCycleOffset = 60;

  /// Minute cycle offset for bidirectional scrolling (10 cycles of 60 minutes)
  static const int minuteCycleOffset = 300;

  /// Hour wheel child count (10 cycles of 12 hours)
  static const int hourWheelChildCount = 120;

  /// Minute wheel child count (10 cycles of 60 minutes)
  static const int minuteWheelChildCount = 600;
}
