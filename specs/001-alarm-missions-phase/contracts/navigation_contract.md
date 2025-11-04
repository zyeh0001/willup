# Navigation Contract: Alarm Missions

**Date**: 2025-10-22
**Feature**: Mission-based alarm dismissal navigation flow

---

## Route Definitions

### 1. Mission Selection Page

**Route**: `/missions`
**Name**: `missions`
**Access**: From existing Missions button, Create/Edit Alarm page

**Query Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `alarmId` | String | No | If provided, mission selection is for this alarm |

**Navigation Behavior**:
- **Entry**: User taps "Missions" button OR taps "Add Mission" in alarm configuration
- **Exit**: User confirms mission (go back to alarm edit) OR denies camera permission (stay on missions page)

**Example**:
```dart
// From Missions button
context.go('/missions');

// From alarm configuration
context.go('/missions?alarmId=alarm_123');
```

---

### 2. Mission Details Bottom Sheet

**Not a Route**: Modal bottom sheet, not in go_router

**Trigger**: User taps mission card on Mission Selection page

**Parameters**:
| Parameter | Type | Description |
|-----------|------|-------------|
| `mission` | Mission | Mission type definition |

**Navigation Behavior**:
- **Entry**: `showModalBottomSheet(context, MissionDetailsSheet(mission))`
- **Exit Options**:
  - Tap "Try Out" → Request camera permission → Navigate to `/missions/execute` OR go back to `/missions` if denied
  - Tap "Save" → Request camera permission → Save to alarm + pop back to alarm edit OR go back to `/missions` if denied
  - Swipe down / tap outside → Close sheet, stay on `/missions`

**Example**:
```dart
showModalBottomSheet(
  context: context,
  builder: (context) => MissionDetailsSheet(mission: photoMission),
);
```

---

### 3. Mission Execution Page

**Route**: `/missions/execute`
**Name**: `missionExecution`
**Access**: From "Try Out" button (demo) OR Alarm Ringing page "Start Mission" button

**Path Parameters**: None
**Extra Data**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `mission` | Mission | Yes | Mission to execute |
| `alarmId` | String? | No | If from alarm, link to alarm |
| `isDemo` | bool | Yes | True if "Try Out", false if real alarm |

**Navigation Behavior**:
- **Entry**:
  - Demo mode: User taps "Try Out" in mission details → execute mission → return to mission details sheet
  - Real mode: Alarm rings → user taps "Start Mission" → execute mission → navigate to Success page on completion
- **Exit Options**:
  - Demo mode: Mission complete → `Navigator.pop()`
  - Real mode: Mission complete → `context.go('/missions/success')`
  - Timeout (30s idle): Real mode only → `context.go('/alarm/ringing/{alarmId}')`

**Example**:
```dart
// Demo mode
context.go('/missions/execute', extra: {
  'mission': photoMission,
  'isDemo': true,
});

// Real alarm mode
context.go('/missions/execute', extra: {
  'mission': photoMission,
  'alarmId': 'alarm_123',
  'isDemo': false,
});
```

---

### 4. Mission Success Page

**Route**: `/missions/success`
**Name**: `missionSuccess`
**Access**: From Mission Execution page after successful completion (real alarm mode only)

**Query Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `alarmId` | String | Yes | Completed alarm ID |

**Navigation Behavior**:
- **Entry**: Mission execution complete (real mode) → automatically navigate here
- **Exit**: User taps "Done" → `context.go('/')` (return to home/alarms list)

**Example**:
```dart
context.go('/missions/success?alarmId=alarm_123');
```

---

### 5. Alarm Ringing Page (Existing - Modified Behavior)

**Route**: `/alarm/ringing/{alarmId}`
**Name**: `alarmRinging`
**Access**: Triggered by alarm schedule

**Modified Behavior**:
- If alarm has mission (`alarm.missionConfig != null`):
  - Show "Start Mission" button → navigates to `/missions/execute`
- If alarm has NO mission:
  - Show "Cancel Alarm" button → dismisses alarm, no navigation

**Navigation from this page**:
```dart
// Start mission
context.go('/missions/execute', extra: {
  'mission': alarm.missionConfig!.mission,
  'alarmId': alarm.id,
  'isDemo': false,
});
```

---

## Navigation Flow Diagram

```
Missions Button → /missions (selection page)
                     │
                     ↓ tap mission card
              ┌─────────────────────┐
              │ Mission Details     │ (bottom sheet)
              │ Sheet               │
              └─────────────────────┘
                     │               │
         ┌───────────┴──────┐        ├→ Save → back to alarm edit
         │                  │        │
         ↓ Try Out          ↓ Save   ↓ Deny Permission
   /missions/execute    (save config) → /missions (stay)
   (demo mode)          + pop back
         │
         ↓ complete
    pop back to sheet


Alarm Triggers → /alarm/ringing/{id}
                     │
                     ↓ Start Mission
                /missions/execute
                (real mode, alarm paused)
                     │                   │
                     ↓ complete          ↓ 30s timeout
              /missions/success     /alarm/ringing/{id}
                     │               (alarm resumes)
                     ↓ Done
                    / (home)
```

---

## Deep Link Support (Future)

**Potential deep links** (not implemented Phase 1):
- `willup://mission/{missionId}` → Open mission selection with specific mission highlighted
- `willup://alarm/{alarmId}/mission` → Open mission selection for specific alarm

---

## Guard Routes (Future)

**Not implemented Phase 1**, but design considerations:
- Mission execution page should prevent back button when `isDemo = false` (real alarm mode)
- Success page should prevent back navigation (force "Done" button)

---

## go_router Configuration

```dart
final router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => HomeScreen(),
    ),
    GoRoute(
      path: '/missions',
      name: 'missions',
      builder: (context, state) {
        final alarmId = state.uri.queryParameters['alarmId'];
        return MissionSelectionPage(alarmId: alarmId);
      },
    ),
    GoRoute(
      path: '/missions/execute',
      name: 'missionExecution',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return MissionExecutionPage(
          mission: extra['mission'] as Mission,
          alarmId: extra['alarmId'] as String?,
          isDemo: extra['isDemo'] as bool,
        );
      },
    ),
    GoRoute(
      path: '/missions/success',
      name: 'missionSuccess',
      builder: (context, state) {
        final alarmId = state.uri.queryParameters['alarmId']!;
        return MissionSuccessPage(alarmId: alarmId);
      },
    ),
    GoRoute(
      path: '/alarm/ringing/:alarmId',
      name: 'alarmRinging',
      builder: (context, state) {
        final alarmId = state.pathParameters['alarmId']!;
        return AlarmRingingPage(alarmId: alarmId);
      },
    ),
  ],
);
```

---

## Back Button Behavior

| Screen | Back Button Allowed | Behavior |
|--------|---------------------|----------|
| Mission Selection | Yes | Return to previous screen (Missions button source or alarm edit) |
| Mission Details Sheet | Yes (swipe down) | Close sheet, stay on Mission Selection |
| Mission Execution (demo) | Yes | Return to Mission Details sheet |
| Mission Execution (real) | **No** | Disabled - user must complete mission or wait for timeout |
| Mission Success | **No** | Disabled - user must tap "Done" button |
| Alarm Ringing | **No** | Disabled - user must complete mission or cancel alarm |

---

## Error Handling

### Camera Permission Denied
- **Location**: Mission Details Sheet → "Try Out" or "Save" tap
- **Behavior**: Show SnackBar error → `Navigator.popUntil(missions selection page)`
- **Navigation**: Stay on `/missions`, user can select different mission

### Timeout During Execution
- **Location**: Mission Execution Page (real mode)
- **Behavior**: Auto-navigate to `/alarm/ringing/{alarmId}` after 30s no interaction
- **State**: Alarm resumes ringing, mission progress reset

### Storage Full During Photo Capture
- **Location**: Mission Execution Page
- **Behavior**: Accept as success (FR-042) → Navigate to Success page with warning message
- **Navigation**: `/missions/success?alarmId={id}` (normal success flow)

---

## Next Contract

State Provider Contract: Riverpod providers for mission selection + execution state management.
