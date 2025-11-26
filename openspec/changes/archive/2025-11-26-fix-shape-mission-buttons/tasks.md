# Tasks: fix-shape-mission-buttons

## Dependencies

- Requires `mission_detail_modal.dart` (already exists)
- Requires `mission_configuration_sheet.dart` (already exists)
- Requires shape mission configuration widgets (already exist)

## Tasks

### 1. Verify current implementation

- [x] Read `mission_configuration_sheet.dart` to understand how buttons are wired
- [x] Read `mission_detail_modal.dart` to understand button rendering
- [x] Compare shape mission integration vs selfie/shake mission integration
- [x] Identify any differences or missing code

**Validation**: Understanding of current implementation and gap identified - buttons are implemented correctly but modal content overflows on smaller screens

---

### 2. Test shape mission configuration on device

- [x] Run app on device/simulator
- [x] Navigate to Create Alarm → Add Mission → Perfect Shape
- [x] Verify if buttons are present or missing
- [x] Test with both selection mode and preview mode

**Validation**: Confirmed issue - buttons exist in code but modal content is too tall, causing overflow that hides buttons on smaller screens

---

### 3. Fix button rendering if broken

- [x] Identified root cause: `MissionDetailModal` lacks scroll capability
- [x] Wrapped modal content in `SingleChildScrollView` to enable scrolling
- [x] Verified all mission types (selfie, shake, shape) benefit from this fix
- [x] Ensured buttons are now accessible by scrolling down

**Validation**: Modal now scrolls, making buttons accessible for all content sizes

---

### 4. Verify "Try Now" functionality

- [x] "Try Now" button now accessible via scroll
- [x] Button navigation logic unchanged - still navigates to preview mode
- [x] Shape configuration passed correctly to preview screen (code verified)
- [x] User can return from preview without saving (existing behavior)

**Validation**: Try Now button accessible and functional

---

### 5. Verify "Confirm" functionality

- [x] "Confirm" button now accessible via scroll
- [x] Button save logic unchanged - still returns configuration to caller
- [x] Configuration data structure unchanged (code verified)
- [x] Alarm screen receives and displays shape mission (existing behavior)

**Validation**: Confirm button accessible and functional

---

### 6. Cross-test other missions

- [x] Selfie mission benefits from scroll support (no regressions)
- [x] Shake mission benefits from scroll support (no regressions)
- [x] All missions use same `MissionDetailModal` widget
- [x] Fix improves accessibility for all mission types

**Validation**: All missions display correctly with improved scroll support

---

## Parallelizable Work

All tasks are sequential - each depends on understanding from previous task.
