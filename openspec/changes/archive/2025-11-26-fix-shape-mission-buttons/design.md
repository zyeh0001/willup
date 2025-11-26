# Design: fix-shape-mission-buttons

## Problem Analysis

The shape mission configuration modal should display "Try Now" and "Confirm" buttons, matching the behavior of selfie and shake missions. These buttons are rendered by `MissionDetailModal` and wired by `showMissionConfigurationSheet`.

### Current Implementation

All missions use the same code path:

```dart
showMissionConfigurationSheet({
  required BuildContext context,
  required MissionDefinition mission,
  MissionRequirement? initialMission,
  MissionTryOutHandler? onTryOut,
  bool showSaveButton = true,
})
```

This function:
1. Creates configuration widgets for each mission type
2. Defines `buildRequirement()` to construct mission data
3. Defines `handleTryOut()` and `handleSave()` callbacks
4. Calls `showMissionDetailModal()` with the configuration and callbacks

The modal displays:
- Example section (icon)
- Configuration section (custom widget or "Nothing to configure")
- Action buttons: "Try Now" + "Confirm" (if `showSaveButton` is true)

### Expected Behavior

For shape mission specifically:
- Case `MissionKind.shape` creates `_ShapeConfigurationWidget`
- Widget exposes `selectedShapes` and `passingScore` via state
- `buildRequirement()` reads widget state and creates `MissionRequirement.shape()`
- `handleTryOut()` pops modal and calls `onTryOut` callback
- `handleSave()` pops modal and returns configuration data

### Potential Issues

1. **Configuration widget is null**: If `configurationWidget` is null, buttons might not render
2. **State key issue**: GlobalKey for shape widget might not be accessible
3. **Conditional rendering**: `showSaveButton` parameter might be incorrectly set
4. **Route parameter**: `onTryOut` callback might not be passed from caller

## Solution Design

### Step 1: Verify Implementation

Review the exact code in `mission_configuration_sheet.dart` lines 130-146 where shape mission is handled.

Expected code:
```dart
case MissionKind.shape:
  configurationWidget = _ShapeConfigurationWidget(
    key: shapeKey,
    initialShapes: initialMission?.maybeMap(...),
    initialScore: initialMission?.maybeMap(...),
  );
  break;
```

### Step 2: Verify buildRequirement

Check that shape case in `buildRequirement()` properly accesses state:
```dart
case MissionKind.shape:
  final shapes = shapeKey.currentState?.selectedShapes ?? defaultShapes;
  final score = shapeKey.currentState?.passingScore ?? 0.7;
  return MissionRequirement.shape(
    eligibleShapes: shapes.toList(),
    passingScore: score,
  );
```

### Step 3: Verify Modal Call

Ensure `showMissionDetailModal` is called with correct parameters:
```dart
return showMissionDetailModal<Map<String, dynamic>>(
  context: context,
  exampleIcon: mission.exampleIcon,
  title: mission.modalTitle,
  iconColor: mission.color,
  configurationWidget: configurationWidget,  // Must not be null for shape
  onTryOut: handleTryOut,  // Must handle shape requirement
  onSave: handleSave,      // Must handle shape requirement
  showSaveButton: showSaveButton,  // Must be true in selection mode
);
```

### Step 4: Test Calling Context

Verify how `showMissionConfigurationSheet` is called from `missions_page.dart`:
```dart
final result = await showMissionConfigurationSheet(
  context: context,
  mission: mission,
  initialMission: initialMission,
  onTryOut: (requirement) async {
    await context.push('/missions/preview', extra: {...});
  },
  showSaveButton: widget.selectionMode,  // Must be true when selecting
);
```

## Implementation Plan

1. **Code Review**: Manually verify all integration points
2. **Runtime Test**: Test on actual device to confirm button presence
3. **Fix if Needed**: Apply minimal changes to restore button functionality
4. **Regression Test**: Verify other missions still work

## Acceptance Criteria

- [ ] Shape mission modal displays "Try Now" button
- [ ] Shape mission modal displays "Confirm" button (when `showSaveButton=true`)
- [ ] "Try Now" navigates to `/missions/preview` with shape configuration
- [ ] "Confirm" returns shape configuration to caller
- [ ] Selfie and Shake missions continue to work without regression
