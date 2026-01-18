import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Camera service for mission photo capture
/// Handles camera initialization, photo capture, and secure cleanup
class CameraService {
  CameraController? _controller;
  List<CameraDescription>? _cameras;

  /// List of captured photo paths for cleanup
  final List<String> _capturedPhotoPaths = <String>[];

  /// Initialize camera with specified type (front/rear)
  /// [useFrontCamera] - true for front camera (selfie), false for rear (mirror)
  Future<CameraController> initializeCamera(bool useFrontCamera) async {
    // Get available cameras
    _cameras ??= await availableCameras();

    if (_cameras == null || _cameras!.isEmpty) {
      throw Exception('No cameras available on this device');
    }

    // Select camera based on mode
    final camera = _cameras!.firstWhere(
      (camera) => useFrontCamera
          ? camera.lensDirection == CameraLensDirection.front
          : camera.lensDirection == CameraLensDirection.back,
      orElse: () => _cameras!.first,
    );

    // Create controller
    _controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    // Initialize controller
    await _controller!.initialize();

    return _controller!;
  }

  /// Capture photo and return XFile.
  /// The photo is tracked for secure cleanup after validation.
  Future<XFile> capturePhoto() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('Camera not initialized');
    }

    if (_controller!.value.isTakingPicture) {
      throw Exception('Camera is already capturing a photo');
    }

    try {
      final XFile photo = await _controller!.takePicture();
      // Track for cleanup
      _capturedPhotoPaths.add(photo.path);
      return photo;
    } catch (e) {
      throw Exception('Failed to capture photo: $e');
    }
  }

  /// Securely delete a captured photo.
  /// Should be called after validation is complete.
  Future<void> deletePhoto(XFile photo) async {
    await deletePhotoAtPath(photo.path);
  }

  /// Securely delete a photo at the given path.
  Future<void> deletePhotoAtPath(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        _capturedPhotoPaths.remove(path);
        if (kDebugMode) {
          debugPrint('CameraService: Deleted photo at $path');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('CameraService: Failed to delete photo at $path: $e');
      }
    }
  }

  /// Delete all tracked captured photos.
  /// Called during cleanup to ensure no photos remain on device.
  Future<void> deleteAllCapturedPhotos() async {
    final paths = List<String>.from(_capturedPhotoPaths);
    for (final path in paths) {
      await deletePhotoAtPath(path);
    }
    _capturedPhotoPaths.clear();
  }

  /// Check camera permission status
  Future<bool> checkPermission() async {
    final status = await Permission.camera.status;
    return status.isGranted;
  }

  /// Request camera permission
  Future<bool> requestPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Get current controller (for preview)
  CameraController? get controller => _controller;

  /// Dispose camera resources and clean up captured photos
  Future<void> dispose() async {
    // Clean up any captured photos before disposing
    await deleteAllCapturedPhotos();
    await _controller?.dispose();
    _controller = null;
  }
}
