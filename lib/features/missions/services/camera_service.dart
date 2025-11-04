import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

/// Camera service for mission photo capture
/// Handles camera initialization, photo capture, and cleanup
class CameraService {
  CameraController? _controller;
  List<CameraDescription>? _cameras;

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

  /// Capture photo and return XFile
  Future<XFile> capturePhoto() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('Camera not initialized');
    }

    if (_controller!.value.isTakingPicture) {
      throw Exception('Camera is already capturing a photo');
    }

    try {
      final XFile photo = await _controller!.takePicture();
      return photo;
    } catch (e) {
      throw Exception('Failed to capture photo: $e');
    }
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

  /// Dispose camera resources
  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
  }
}
