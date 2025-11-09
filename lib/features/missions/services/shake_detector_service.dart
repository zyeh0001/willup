import 'package:shake/shake.dart';

/// Service for detecting phone shakes using accelerometer
/// Tracks shake count and notifies listeners on each shake detection
class ShakeDetectorService {
  ShakeDetector? _detector;
  int _shakeCount = 0;
  Function(int)? _onShakeDetected;

  /// Start listening for shake events
  /// [onShakeDetected] callback is called with current shake count after each shake
  /// [sensitivity] controls how sensitive the shake detection is (default: 2.5)
  void startListening(
    Function(int) onShakeDetected, {
    double sensitivity = 2.5,
  }) {
    _onShakeDetected = onShakeDetected;
    _shakeCount = 0;

    // Initialize shake detector with configurable sensitivity
    // Lower values = more sensitive, higher values = less sensitive
    _detector = ShakeDetector.waitForStart(
      shakeSlopTimeMS: 500, // Minimum time between shakes
      shakeCountResetTime: 3000, // Reset internal shake count after 3 seconds
      minimumShakeCount: 1, // Trigger on single shake
      shakeThresholdGravity: sensitivity, // Sensitivity threshold
      onPhoneShake: (event) {
        _shakeCount++;
        _onShakeDetected?.call(_shakeCount);
      },
    );

    _detector?.startListening();
  }

  /// Stop listening for shake events and cleanup resources
  void stopListening() {
    _detector?.stopListening();
    _detector = null;
    _onShakeDetected = null;
    _shakeCount = 0;
  }

  /// Get current shake count
  int get currentCount => _shakeCount;
}
