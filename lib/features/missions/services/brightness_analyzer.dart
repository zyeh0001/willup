import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Brightness analyzer for photo validation
/// Calculates average pixel brightness to ensure adequate lighting
class BrightnessAnalyzer {
  /// Calculate brightness of photo
  /// Returns value between 0.0 (black) and 1.0 (white)
  /// Threshold for validation: > 0.6
  Future<double> calculateBrightness(XFile photo) async {
    try {
      // Read image bytes
      final bytes = await File(photo.path).readAsBytes();

      // Decode image
      final image = img.decodeImage(bytes);
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      double totalBrightness = 0.0;
      int pixelCount = 0;

      // Iterate through all pixels
      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);

          // Extract RGB values and normalize to 0-1
          final r = pixel.r / 255.0;
          final g = pixel.g / 255.0;
          final b = pixel.b / 255.0;

          // Calculate average brightness for this pixel
          final brightness = (r + g + b) / 3.0;
          totalBrightness += brightness;
          pixelCount++;
        }
      }

      // Calculate average brightness across all pixels
      final averageBrightness = totalBrightness / pixelCount;

      // Debug output
      debugPrint(
        '🔆 Brightness calculated: $averageBrightness (threshold: 0.35)',
      );

      return averageBrightness;
    } catch (e) {
      throw Exception('Failed to calculate brightness: $e');
    }
  }
}
