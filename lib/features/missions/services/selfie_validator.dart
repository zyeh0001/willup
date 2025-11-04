import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:willup/features/missions/services/brightness_analyzer.dart';

/// Validation result for selfie mission
class ValidationResult {
  final bool success;
  final String? errorMessage;

  ValidationResult({
    required this.success,
    this.errorMessage,
  });
}

/// Selfie validator using ML Kit face detection and brightness analysis
/// Validates two modes: selfie (smile) and mirror selfie (angle)
class SelfieValidator {
  final BrightnessAnalyzer _brightnessAnalyzer = BrightnessAnalyzer();

  /// Validate photo based on mission requirements
  /// [photo] - Captured photo
  /// [requireMirror] - true for mirror mode, false for selfie mode
  Future<ValidationResult> validate(XFile photo, bool requireMirror) async {
    try {
      // Step 1: Check brightness (must be > 0.35 - adjusted for realistic indoor lighting)
      final brightness = await _brightnessAnalyzer.calculateBrightness(photo);
      debugPrint('🔆 Photo brightness: $brightness (threshold: 0.35)');

      if (brightness <= 0.35) {
        return ValidationResult(
          success: false,
          errorMessage:
              'Please turn on the light or move to a brighter area',
        );
      }

      // Step 2: Detect faces using ML Kit
      final inputImage = InputImage.fromFilePath(photo.path);
      final faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true, // For smile detection
          enableLandmarks: true,
          enableTracking: false,
        ),
      );

      final faces = await faceDetector.processImage(inputImage);

      // Step 3: Validate face count (exactly 1)
      if (faces.isEmpty) {
        await faceDetector.close();
        return ValidationResult(
          success: false,
          errorMessage: 'No face detected. Please try again',
        );
      }

      if (faces.length > 1) {
        await faceDetector.close();
        return ValidationResult(
          success: false,
          errorMessage:
              'Multiple faces detected. Please ensure only you are in the frame',
        );
      }

      final face = faces.first;

      // Step 4: Mode-specific validation
      if (!requireMirror) {
        // Selfie mode: front-facing + smiling
        final result = _validateSelfieMode(face);
        await faceDetector.close();
        return result;
      } else {
        // Mirror mode: sideways angle + centered
        final result = _validateMirrorMode(face, inputImage);
        await faceDetector.close();
        return result;
      }
    } catch (e) {
      return ValidationResult(
        success: false,
        errorMessage: 'Validation failed: ${e.toString()}',
      );
    }
  }

  /// Validate selfie mode (smile + front-facing)
  ValidationResult _validateSelfieMode(Face face) {
    // Check face angle (Euler Y < 15° for front-facing)
    final eulerY = face.headEulerAngleY?.abs() ?? 0.0;
    if (eulerY >= 15) {
      return ValidationResult(
        success: false,
        errorMessage: 'Please face the camera directly',
      );
    }

    // Check smile probability (> 0.7)
    final smileProbability = face.smilingProbability ?? 0.0;
    if (smileProbability <= 0.7) {
      return ValidationResult(
        success: false,
        errorMessage: 'Please smile for the camera',
      );
    }

    return ValidationResult(success: true);
  }

  /// Validate mirror mode (front-facing with phone visible + centered)
  ///
  /// Mirror selfies are taken by facing the mirror directly (not sideways),
  /// so we expect a front-facing angle (Euler Y close to 0°, max 20° deviation).
  ValidationResult _validateMirrorMode(Face face, InputImage inputImage) {
    // Check face is front-facing (Euler Y should be close to 0° for mirror selfies)
    // Allow up to 20° deviation for natural head positioning
    final eulerY = face.headEulerAngleY?.abs() ?? 0.0;
    if (eulerY > 20) {
      return ValidationResult(
        success: false,
        errorMessage: 'Please face the mirror directly',
      );
    }

    // Check horizontal centering (within 30% of image width)
    // More lenient than selfie mode since phone is held at arm's length
    final imageWidth = inputImage.metadata?.size.width ?? 0;
    final faceX = face.boundingBox.center.dx;
    final imageCenterX = imageWidth / 2;
    final distanceFromCenter = (faceX - imageCenterX).abs();
    final maxDistance = imageWidth * 0.30;

    if (distanceFromCenter > maxDistance) {
      return ValidationResult(
        success: false,
        errorMessage: 'Please center yourself in the frame',
      );
    }

    return ValidationResult(success: true);
  }
}
