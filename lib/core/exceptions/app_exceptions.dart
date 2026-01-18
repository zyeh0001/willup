/// Base class for all WillUp application exceptions.
/// Use specific subclasses for different error categories.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Exception thrown when camera operations fail.
class CameraException extends AppException {
  const CameraException(super.message);

  /// No cameras available on the device
  const CameraException.notAvailable()
      : super('No cameras available on this device');

  /// Camera is not initialized
  const CameraException.notInitialized() : super('Camera not initialized');

  /// Camera is already in use
  const CameraException.busy() : super('Camera is already capturing a photo');

  /// Failed to capture photo
  factory CameraException.captureFailed(Object error) {
    return CameraException('Failed to capture photo: $error');
  }
}

/// Exception thrown when storage operations fail.
class StorageException extends AppException {
  const StorageException(super.message);

  /// Storage is not initialized
  const StorageException.notInitialized()
      : super('Storage not initialized. Call init() first.');

  /// Failed to read data
  factory StorageException.readFailed(String key, Object error) {
    return StorageException('Failed to read $key: $error');
  }

  /// Failed to write data
  factory StorageException.writeFailed(String key, Object error) {
    return StorageException('Failed to write $key: $error');
  }

  /// Failed to delete data
  factory StorageException.deleteFailed(String key, Object error) {
    return StorageException('Failed to delete $key: $error');
  }
}

/// Exception thrown when validation operations fail.
class ValidationException extends AppException {
  const ValidationException(super.message);

  /// Photo validation failed
  factory ValidationException.photoValidationFailed(String reason) {
    return ValidationException('Photo validation failed: $reason');
  }

  /// Shape validation failed
  factory ValidationException.shapeValidationFailed(double score) {
    return ValidationException(
      'Shape validation failed with score: ${(score * 100).toInt()}%',
    );
  }

  /// Mission validation failed
  factory ValidationException.missionFailed(String missionType, String reason) {
    return ValidationException('$missionType mission failed: $reason');
  }
}

/// Exception thrown when permission requests fail.
class PermissionException extends AppException {
  const PermissionException(super.message);

  /// Permission was denied by user
  const PermissionException.denied(String permission)
      : super('$permission permission denied');

  /// Permission is permanently denied
  const PermissionException.permanentlyDenied(String permission)
      : super('$permission permission permanently denied. Please enable in Settings.');

  /// Permission is restricted by system
  const PermissionException.restricted(String permission)
      : super('$permission permission restricted by device policy');
}

/// Exception thrown when alarm operations fail.
class AlarmException extends AppException {
  const AlarmException(super.message);

  /// Alarm not found
  const AlarmException.notFound(String alarmId)
      : super('Alarm not found: $alarmId');

  /// Failed to schedule alarm
  factory AlarmException.scheduleFailed(String alarmId, Object error) {
    return AlarmException('Failed to schedule alarm $alarmId: $error');
  }

  /// Failed to cancel alarm
  factory AlarmException.cancelFailed(String alarmId, Object error) {
    return AlarmException('Failed to cancel alarm $alarmId: $error');
  }
}

/// Exception thrown when mode operations fail.
class ModeException extends AppException {
  const ModeException(super.message);

  /// Mode not found
  const ModeException.notFound(String modeId) : super('Mode not found: $modeId');

  /// Cannot delete built-in mode
  const ModeException.cannotDeleteBuiltIn()
      : super('Cannot delete built-in mode');

  /// Mode session already active
  const ModeException.sessionAlreadyActive()
      : super('An active session is already running.');
}

/// Exception thrown when image processing fails.
class ImageProcessingException extends AppException {
  const ImageProcessingException(super.message);

  /// Failed to decode image
  const ImageProcessingException.decodeFailed()
      : super('Failed to decode image');

  /// Image is too dark
  const ImageProcessingException.tooDark()
      : super('Image is too dark for processing');

  /// No face detected
  const ImageProcessingException.noFaceDetected()
      : super('No face detected in image');
}
