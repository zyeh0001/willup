# Selfie Mission Execution Design

## Context
The selfie mission requires on-device validation using Google ML Kit Face Detection to verify that users are either taking a proper selfie (front-facing with smile) or standing in front of a mirror (rear camera, sideways angle). All validation must run locally without cloud connectivity or API keys to ensure privacy and offline functionality.

## Goals
- Implement reliable on-device face detection using `google_mlkit_face_detection`
- Validate two distinct photo mission types: selfie and mirror selfie
- Ensure all processing is local and offline (no cloud dependencies)
- Provide clear, actionable error messages for validation failures
- Maintain dark theme UI consistency

## Non-Goals
- Cloud-based AI validation (all processing is on-device)
- Support for multiple faces in frame (exactly 1 face required)
- Custom ML model training (use ML Kit's pre-trained models)

## Decisions

### Decision 1: Use Google ML Kit Face Detection
**Choice**: `google_mlkit_face_detection` package

**Why**:
- Runs entirely on-device (no API key, no cloud connectivity)
- Provides face landmark detection, angle detection (Euler angles), and smile probability
- Well-maintained official Google package
- Supports both Android and iOS

**Alternatives considered**:
- `firebase_ml_vision` - Deprecated, requires Firebase setup
- Custom TensorFlow Lite model - More complex, requires training data
- Cloud Vision API - Requires internet, costs money, privacy concerns

### Decision 2: Camera Selection Based on Mission Type
**Choice**:
- Selfie mode (`requireMirror: false`) → Front camera
- Mirror mode (`requireMirror: true`) → Rear camera

**Why**:
- Front camera is natural for selfies (user sees themselves)
- Rear camera is required for mirror photos (user photographs their reflection)
- Matches user mental model and real-world usage

### Decision 3: Validation Flow Order
**Choice**: Brightness → Face Count → Face-Specific Checks

**Order**:
1. Check brightness first (fast pixel calculation)
2. Run ML Kit face detection
3. Validate face count (exactly 1)
4. Check mode-specific criteria (angle, smile, position)

**Why**:
- Fail fast on brightness (cheapest check)
- Face detection is more expensive, run only if brightness passes
- Specific validation only matters if we have exactly 1 face

### Decision 4: Validation Thresholds

#### Brightness
- **Threshold**: Average pixel value > 0.6 (on 0-1 scale)
- **Rationale**: Ensures light is on, prevents dark photos from passing

#### Selfie Mode Validation
- **Face angle (Euler Y)**: < 15°
  - **Rationale**: Front-facing requirement, allows small head movements
- **Smile probability**: > 0.7
  - **Rationale**: Clear smile detection, not just neutral expression

#### Mirror Mode Validation
- **Face angle (Euler Y)**: 10° to 45°
  - **Rationale**: User should be angled toward mirror (not directly facing camera), but not completely sideways
- **Horizontal centering**: Face within 25% of image width from center
  - **Rationale**: User should be centered in frame, prevents extreme edge positioning

**Alternatives considered**:
- Stricter thresholds (e.g., smile > 0.8) - Too difficult, high failure rate
- Looser thresholds (e.g., angle < 30°) - Too easy to game
- Multiple face requirement for mirror - Unreliable, reflections vary

### Decision 5: Error Message Granularity
**Choice**: Specific error messages for each validation failure

**Messages**:
- "No face detected. Please try again"
- "Multiple faces detected. Please ensure only you are in the frame"
- "Please smile for the camera" (selfie mode, not smiling)
- "Please face the camera directly" (selfie mode, wrong angle)
- "Please angle yourself towards the mirror" (mirror mode, wrong angle)
- "Please center yourself in the frame" (mirror mode, not centered)
- "Please turn on the light or move to a brighter area" (brightness failure)

**Why**:
- Users need actionable feedback to correct their photo
- Generic "validation failed" message is frustrating
- Specific messages reduce retry attempts

## Technical Architecture

### Component Structure
```
CameraService (camera.dart)
├── initializeCamera(useFrontCamera: bool)
├── capturePhoto() -> XFile
└── dispose()

BrightnessAnalyzer (brightness_analyzer.dart)
└── calculateBrightness(XFile photo) -> double

SelfieValidator (selfie_validator.dart)
├── validate(XFile photo, bool requireMirror) -> ValidationResult
└── ValidationResult { bool success, String? errorMessage }

SelfieExecutionScreen (UI)
├── Camera preview
├── Instructional text
├── Capture button
└── Error display
```

### Validation Algorithm Pseudocode

```dart
ValidationResult validate(XFile photo, bool requireMirror) {
  // Step 1: Check brightness
  brightness = await calculateBrightness(photo);
  if (brightness <= 0.6) {
    return ValidationResult(
      success: false,
      errorMessage: "Please turn on the light or move to a brighter area"
    );
  }

  // Step 2: Detect faces
  inputImage = InputImage.fromFilePath(photo.path);
  faceDetector = FaceDetector(options: FaceDetectorOptions(
    enableClassification: true,  // For smile detection
    enableLandmarks: true,
    enableTracking: false,
  ));
  faces = await faceDetector.processImage(inputImage);

  // Step 3: Check face count
  if (faces.isEmpty) {
    return ValidationResult(success: false, errorMessage: "No face detected. Please try again");
  }
  if (faces.length > 1) {
    return ValidationResult(success: false, errorMessage: "Multiple faces detected. Please ensure only you are in the frame");
  }

  face = faces.first;

  // Step 4: Mode-specific validation
  if (!requireMirror) {
    // Selfie mode
    if (face.headEulerAngleY >= 15) {
      return ValidationResult(success: false, errorMessage: "Please face the camera directly");
    }
    if (face.smilingProbability == null || face.smilingProbability! <= 0.7) {
      return ValidationResult(success: false, errorMessage: "Please smile for the camera");
    }
  } else {
    // Mirror mode
    if (face.headEulerAngleY < 10 || face.headEulerAngleY > 45) {
      return ValidationResult(success: false, errorMessage: "Please angle yourself towards the mirror");
    }

    // Check horizontal centering (within 25% of width from center)
    imageWidth = inputImage.metadata?.size.width ?? 0;
    faceX = face.boundingBox.center.dx;
    imageCenterX = imageWidth / 2;
    distanceFromCenter = (faceX - imageCenterX).abs();
    maxDistance = imageWidth * 0.25;

    if (distanceFromCenter > maxDistance) {
      return ValidationResult(success: false, errorMessage: "Please center yourself in the frame");
    }
  }

  // All checks passed
  faceDetector.close();
  return ValidationResult(success: true);
}
```

### Brightness Calculation Algorithm

```dart
Future<double> calculateBrightness(XFile photo) async {
  bytes = await photo.readAsBytes();
  image = img.decodeImage(bytes);

  totalBrightness = 0.0;
  pixelCount = 0;

  for (pixel in image.pixels) {
    r = pixel.r / 255.0;
    g = pixel.g / 255.0;
    b = pixel.b / 255.0;
    brightness = (r + g + b) / 3.0;
    totalBrightness += brightness;
    pixelCount++;
  }

  averageBrightness = totalBrightness / pixelCount;
  return averageBrightness;
}
```

## Risks / Trade-offs

### Risk 1: Face Detection Accuracy
**Risk**: ML Kit may not detect faces in all lighting conditions or angles

**Mitigation**:
- Brightness check ensures adequate lighting before face detection
- Provide clear error messages to help users adjust
- Allow unlimited retries

### Risk 2: Performance on Older Devices
**Risk**: Image processing + face detection may be slow on budget devices

**Mitigation**:
- Show loading indicator during validation
- Optimize image resolution if needed (resize before processing)
- Consider timeout for validation (10 seconds max)

**Trade-off**: Accuracy vs. speed - prioritize accuracy since this is alarm dismissal

### Risk 3: False Negatives (Valid Photo Rejected)
**Risk**: Strict thresholds may reject valid attempts

**Mitigation**:
- Thresholds chosen based on typical ranges (not too strict)
- Allow unlimited retries with clear feedback
- Monitor failure rates in beta testing and adjust thresholds

**Trade-off**: Security vs. UX - prioritize UX with reasonable thresholds

### Risk 4: Euler Angle Edge Cases
**Risk**: Euler Y angle may behave unexpectedly at extreme rotations

**Mitigation**:
- Use absolute value if needed: `abs(face.headEulerAngleY)`
- Test with real devices at various angles
- Document expected angle ranges in code comments

## Migration Plan
N/A - This is new functionality, no existing data to migrate

## Open Questions
1. **Should we add a "Try Now" feature in mission config modal?**
   - Allows users to test mission before saving
   - May require duplicate camera service integration in modal
   - Decision: Defer to post-MVP

2. **Should we provide visual guides (overlays) for proper positioning?**
   - Face outline overlay for centering
   - Smile indicator
   - Decision: Defer to post-MVP, start with text instructions

3. **Should we log validation attempts for debugging?**
   - Could help identify common failure modes
   - Privacy implications
   - Decision: Add debug logging (local only) for development, remove in production

4. **Should we cache FaceDetector instance?**
   - Could improve performance
   - May cause memory issues
   - Decision: Create/dispose per validation to avoid memory leaks
