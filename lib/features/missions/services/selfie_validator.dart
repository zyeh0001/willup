import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:willup/features/missions/services/brightness_analyzer.dart';
import 'package:image/image.dart' as img;

/// Validation result for selfie mission
class ValidationResult {
  final bool success;
  final String? errorMessage;

  ValidationResult({required this.success, this.errorMessage});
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
          errorMessage: 'Please turn on the light or move to a brighter area',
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
        // Mirror mode: face size validation
        final result = await _validateMirrorMode(face, photo, inputImage);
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

  /// Validate mirror mode (lenient validation with face size check)
  ///
  /// Mirror selfies are taken in front of a mirror showing the user's reflection.
  /// The phone often covers part of the face, and users look at the screen (not camera).
  /// Position and expression vary widely based on mirror location and phone angle.
  ///
  /// Validation:
  /// 1. Face is detected (proves person is present)
  /// 2. Face size is reasonable (not too small, not too large)
  Future<ValidationResult> _validateMirrorMode(
    Face face,
    XFile photo,
    InputImage inputImage,
  ) async {
    // Get image dimensions from the photo file
    // inputImage.metadata.size may be null or 0 on some devices
    int imageWidth = inputImage.metadata?.size.width.toInt() ?? 0;
    int imageHeight = inputImage.metadata?.size.height.toInt() ?? 0;

    // Fallback: If metadata dimensions are invalid, decode the image to get actual size
    if (imageWidth == 0 || imageHeight == 0) {
      debugPrint(
        '⚠️ InputImage metadata has invalid dimensions, decoding image file...',
      );
      try {
        final bytes = await File(photo.path).readAsBytes();
        final image = img.decodeImage(bytes);
        if (image != null) {
          imageWidth = image.width;
          imageHeight = image.height;
          debugPrint('✅ Decoded image dimensions: ${imageWidth}x$imageHeight');
        }
      } catch (e) {
        debugPrint('❌ Failed to decode image: $e');
      }
    }

    final imageArea = imageWidth * imageHeight;

    // If we still couldn't get valid dimensions, skip size check
    if (imageArea == 0) {
      debugPrint(
        '⚠️ Unable to determine image dimensions, skipping face size check',
      );
      return ValidationResult(success: true);
    }

    // Calculate face area
    final faceWidth = face.boundingBox.width;
    final faceHeight = face.boundingBox.height;
    final faceArea = faceWidth * faceHeight;

    // Calculate face size as percentage of image area
    final facePercentage = (faceArea / imageArea) * 100;

    debugPrint('🎯 Mirror validation - Face size check:');
    debugPrint(
      '   - Image size: ${imageWidth}x$imageHeight (area: $imageArea)',
    );
    debugPrint('   - Face bounding box: ${face.boundingBox}');
    debugPrint('   - Face area: $faceArea');
    debugPrint('   - Face percentage: ${facePercentage.toStringAsFixed(1)}%');

    // Check if face is too small (< 1.5% of image area)
    // Extremely lenient - only prevents completely empty frames or camera pointing at wrong place
    if (facePercentage < 1.5) {
      debugPrint(
        '   ❌ Face too small (${facePercentage.toStringAsFixed(1)}% < 1.5%)',
      );
      return ValidationResult(
        success: false,
        errorMessage: 'Stand closer to the mirror - your face is too small',
      );
    }

    // Check if face is too large (> 80% of image area)
    // This prevents extreme close-ups where face fills entire frame
    // Very lenient threshold - allows most natural mirror selfie compositions
    if (facePercentage > 80.0) {
      debugPrint(
        '   ❌ Face too large (${facePercentage.toStringAsFixed(1)}% > 80%)',
      );
      return ValidationResult(
        success: false,
        errorMessage: 'Step back a bit - you are too close to the mirror',
      );
    }

    debugPrint(
      '   ✅ Face size validated (${facePercentage.toStringAsFixed(1)}% is within 1.5-80% range)',
    );
    return ValidationResult(success: true);
  }
}
