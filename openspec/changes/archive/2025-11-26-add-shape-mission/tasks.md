# Tasks: add-shape-mission

## Dependencies

- Requires existing mission orchestration infrastructure (mission-execution spec)
- Requires mission preview mode infrastructure (mission-preview spec)

## Tasks

### 1. Add shape mission dependencies

- [x] Add new packages to `pubspec.yaml`:
  - `vector_math` for geometric calculations (already available as transitive dependency)
  - `vibration` for haptic feedback (already in pubspec.yaml)
- [x] Run `flutter pub get` to install.

**Validation**: `flutter pub get` succeeds, packages appear in `pubspec.lock`

---

### 2. Create ShapeType enum and ShapeMission model

- [x] Add to `lib/features/alarm/models/mission_requirement.dart`:
  - Add `ShapeType` enum with values: `circle`, `triangle`, `square`
  - Add `MissionRequirement.shape()` factory constructor with parameters:
    - `eligibleShapes`: `List<ShapeType>` (default: all three)
    - `passingScore`: `double` (default: 0.7)
    - `inactivityTimeoutSeconds`: `int` (default: 30)
- [x] Run `dart run build_runner build --delete-conflicting-outputs` to regenerate freezed files.

**Validation**: Model compiles, JSON serialization works in unit test

---

### 3. Implement ShapeValidator service

- [x] Create `lib/features/missions/services/shape_validator.dart`:
  - `ShapeValidationResult` class with `score` (double) and `passed` (bool)
  - `ShapeValidator` class with:
    - `validate(List<Offset> points, ShapeType target, double threshold)` method
    - `_normalizeStroke()` - center, scale, optional rotation
    - `_resamplePoints()` - resample to 64 evenly-spaced points
    - `_calculateCircleScore()` - compare to unit circle
    - `_calculateTriangleScore()` - compare to equilateral triangle
    - `_calculateSquareScore()` - compare to unit square
    - `_pointToLineDistance()` - geometric helper

**Validation**: Unit tests pass for each shape type with known good/bad strokes

---

### 4. Create shape drawing canvas widget

- [x] Create `lib/features/missions/presentation/widgets/shape_drawing_canvas.dart`:
  - `ShapeDrawingCanvas` StatefulWidget using `GestureDetector` + `CustomPainter`
  - Captures touch points on `onPanStart`, `onPanUpdate`, `onPanEnd`
  - Renders stroke in real-time using `CustomPainter`
  - Exposes `onStrokeComplete(List<Offset> points)` callback
  - Uses theme colors (no hardcoded values)

**Validation**: Widget renders, captures strokes, callback fires on finger lift

---

### 5. Create shape mission execution screen

- [x] Create `lib/features/missions/presentation/shape_execution_screen.dart`:
  - Displays target shape instruction (e.g., "Draw a circle")
  - Hosts `ShapeDrawingCanvas` widget
  - On stroke complete: calls `ShapeValidator.validate()`
  - Displays accuracy score after validation
  - On success (>= threshold): navigates to success screen
  - On failure: triggers haptic feedback, clears canvas for retry
  - Integrates with native timeout for 30s timeout
  - Supports preview mode (no alarm dismissal)

**Validation**: Screen navigates correctly, validation triggers, retry works

---

### 6. Create shape mission configuration widgets

- [x] Create `lib/features/missions/presentation/widgets/shape_mission_config.dart`:
  - `ShapeSelectionWidget` - multi-select for Circle, Triangle, Square, Random
  - `PassingScoreSelector` - single-select for 60%, 70%, 80%, 90%
  - Extract current configuration, return `ShapeMission` on save

**Validation**: Widgets render, configuration saves correctly

---

### 7. Add shape mission to missions page

- [x] Update `lib/features/missions/presentation/widgets/mission_configuration_sheet.dart`:
  - Add Shape mission to `missionCatalog`
  - Replace `MissionKind.repeatSentence` with `MissionKind.shape`
  - Add shape configuration widget integration
  - Wire up "Try Now" button for preview mode
  - Wire up "Save" button to return `MissionRequirement.shape()`

**Validation**: Shape mission appears in list, modal opens, configuration works

---

### 8. Add shape mission route

- [x] Update `lib/app/router.dart`:
  - Add route `/missions/execute/shape`
  - Add route `/missions/preview/shape`
  - Route accepts shape configuration via extras
  - Route supports preview mode flag
- [x] Update `lib/features/missions/services/mission_orchestrator.dart`:
  - Handle `ShapeMission` type in routing logic

**Validation**: Navigation to shape mission works from alarm and preview

---

### 9. Remove voice mission references

- [x] Update `lib/features/alarm/models/mission_requirement.dart`:
  - Remove `MissionRequirement.voice()` factory constructor (replaced with shape)
  - Run `dart run build_runner build --delete-conflicting-outputs`
- [x] Remove voice mission from `mission_configuration_sheet.dart`
- [x] Update `create_edit_alarm_screen.dart` to handle shape instead of voice
- [x] Remove microphone permission from `permission_service.dart`
- [x] Add `missionShape` color to `dark_theme.dart`

**Validation**: No voice mission references remain, app compiles

---

### 10. Update mission-preview spec for shape mission

- [x] Update scenarios in `mission-preview` spec to include shape mission:
  - Add "User tries out Shape mission from missions page" scenario
  - Add "Shape mission with custom configuration" scenario

**Validation**: `openspec validate add-shape-mission --strict` passes

---

### 11. Integration testing

Test full flow:

- [ ] Configure alarm with shape mission
- [ ] Trigger alarm
- [ ] Start mission → draw shape → validate → success/failure
- [ ] Test sequential missions with shape in middle
- [ ] Test preview mode
- [ ] Test timeout behavior

**Validation**: All flows work end-to-end on device

---

## Parallelizable Work

Tasks 3 and 4 can be done in parallel (validator service and canvas widget are independent).

Tasks 6 and 7 depend on task 2 (model) but can overlap once model exists.

Task 9 can be done at any point (independent cleanup).
