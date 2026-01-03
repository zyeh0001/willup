# Permission System Migration Plan

**Date:** 2026-01-01
**Status:** Proposed
**Migration Strategy:** Option B - Guided Onboarding with Action-Level Permissions

---

## Table of Contents

1. [Current State Analysis](#current-state-analysis)
2. [Problems with Current Approach](#problems-with-current-approach)
3. [Proposed Solution: Guided Onboarding](#proposed-solution-guided-onboarding)
4. [Implementation Plan](#implementation-plan)
5. [Technical Specifications](#technical-specifications)
6. [Migration Roadmap](#migration-roadmap)
7. [Success Metrics](#success-metrics)

---

## Current State Analysis

### Alarms Feature

**Current Behavior:**
- Permissions requested **on page load** (first visit or if permissions revoked)
- Shows full-screen "Permissions Required" setup screen
- Blocks access to alarms list until user interacts with permission wizard

**Permissions Requested:**
| Permission | Key | Type | Purpose |
|------------|-----|------|---------|
| Notifications | `alarm.notification` | Runtime | Trigger alarms when app is closed |
| Exact Alarm | `alarm.exactAlarm` | Special Settings | Precise alarm scheduling (Android 12+) |

**User Flow:**
```
User opens Alarms page
  ↓
Check: Has permissions? Onboarding completed?
  ↓
NO → Full-screen "Permissions Required" setup
      User clicks "Setup Permissions"
      → Permission wizard (2 permissions)
      → Wizard dismissible (user can skip)
  ↓
YES → Show alarms list with FAB
      User clicks FAB → Create alarm
```

**Code Locations:**
- Permission check: `lib/features/alarm/presentation/alarms_page.dart:159-188`
- Setup screen: `lib/features/alarm/presentation/alarms_page.dart:251-285`
- Permission wizard: `lib/features/alarm/presentation/alarms_page.dart:287-320`
- Providers: `lib/features/alarm/providers/alarm_permissions_provider.dart`

---

### Modes Feature

**Current Behavior:**
- Permissions requested **on page load** (first visit or if permissions revoked)
- Shows full-screen "Permissions Required" setup screen
- Blocks access to modes list until user interacts with permission wizard

**Permissions Requested:**
| Permission | Key | Type | Purpose |
|------------|-----|------|---------|
| Usage Access | `appBlocker.usageAccess` | Special Settings | Detect active apps |
| Notification Listener | `appBlocker.notificationListener` | Special Settings | Detect browser navigation |
| Accessibility | `appBlocker.accessibility` | Special Settings | Intercept app launches |

**User Flow:**
```
User opens Modes page
  ↓
Check: Has permissions? Onboarding completed?
  ↓
NO → Full-screen "Permissions Required" setup
      User clicks "Setup Permissions"
      → Permission wizard (3 permissions)
      → Wizard dismissible (user can skip)
  ↓
YES → Show modes list with FAB
```

**Code Locations:**
- Permission check: `lib/features/modes/presentation/modes_page.dart:338-363`
- Setup screen: `lib/features/modes/presentation/modes_page.dart:376-410`
- Permission wizard: `lib/features/modes/presentation/modes_page.dart:413-445`
- Providers: `lib/features/modes/providers/modes_permissions_provider.dart`

---

### What's Missing

#### Scheduled Mode Notifications
- ❌ **Notification permission NOT requested for scheduled modes**
- Scheduled modes fire notifications at configured times, but permission is never requested
- Notifications silently fail on Android 13+ if permission not granted
- **Fix Added:** Request `alarm.notification` when user enables schedule in mode settings
  - Location: `lib/features/modes/presentation/mode_setting_screen.dart:89-129`
  - Location: `lib/features/modes/models/mode_permission_steps.dart`

---

## Problems with Current Approach

### 1. Requesting Permissions Too Early

**Problem:** Users see permission requests before understanding what the app does.

**Impact:**
- Higher denial rate (users don't trust the app yet)
- Confusing UX (why does a timer app need accessibility?)
- Intimidating first impression (3 scary Android permissions)

**Example:**
```
User opens Modes page for first time
  ↓
Immediately shown:
  "WillUp needs special permissions to block apps..."
  - Usage Access
  - Notification Listener
  - Accessibility Service
  ↓
User thinks: "Why does a timer need all this? Sketchy!"
  ↓
User denies or uninstalls
```

### 2. All-or-Nothing Permission Requests

**Problem:** Modes requests ALL app blocker permissions, even if user doesn't want app blocking.

**Scenario:**
- User just wants a simple sleep timer with white noise
- User sees 3 scary Android permissions
- User doesn't understand these are only for app blocking (optional feature)

**Why This Happens:**
- `hasAllModesPermissionsProvider` checks for all app blocker permissions
- Blocks access to modes list if any permission missing
- No distinction between core features (timer, white noise) and optional features (app blocking)

### 3. Lack of Context

**Problem:** Users don't understand WHY each permission is needed.

**Current Permission Wizard:**
```
Notifications
○ Allow WillUp to trigger alarms when the app is closed.
   [Grant]

Exact alarm scheduling
○ Ensure alarms ring at precisely the scheduled time.
   [Grant]
```

**What's Missing:**
- No visual showing what the feature does
- No clear benefit to the user
- Generic descriptions that could apply to any app

### 4. Poor Onboarding Flow

**Problem:** No guided experience - users thrown into empty screens.

**Current First-Time Experience:**
```
Alarms:
1. Open app → Permission wizard
2. Grant/skip → Empty list
3. User must figure out how to create alarm
4. User must discover missions feature

Modes:
1. Open app → Permission wizard
2. Grant/skip → List of 2 default modes
3. User must figure out how to use modes
4. User doesn't understand difference between Sleep/Focus modes
5. User doesn't discover app blocking feature
```

---

## Proposed Solution: Guided Onboarding

### Philosophy

**"Show, don't tell - guide users to create their first alarm/mode"**

Use interactive tooltips, spotlights, and arrows to walk users through:
1. Creating their first alarm with a mission
2. Starting their first mode session
3. Enabling optional features (app blocking)

**Permissions are requested contextually** as part of the guided flow, with clear explanations of WHY each is needed.

---

### User Experience: Alarms Onboarding

#### Step-by-Step Flow

**Step 1: Welcome to Alarms**
```
[Screen: Empty alarms list]
[Spotlight: FAB highlighted]
[Tooltip with arrow pointing to FAB]

"Welcome to Alarms! 👋
Tap here to create your first alarm."

[Skip] [Next]
```

**Step 2: Set Wake-Up Time**
```
[Screen: Create alarm - time picker visible]
[Tooltip]

"Set when you want to wake up.
Try setting it for tomorrow morning!"

[Back] [Next]
```

**Step 3: Choose a Mission**
```
[Screen: Create alarm - missions section]
[Spotlight: Mission picker highlighted]
[Tooltip with arrow]

"Missions make waking up easier!
Tap here to choose how you'll dismiss your alarm."

[Back] [Next]
```

**Step 4: Mission Recommendation**
```
[Screen: Mission selection page]
[Spotlight: Mirror Selfie mission highlighted]
[Tooltip]

"📸 Mirror Selfie Mission (Recommended)

Take a photo in front of a mirror to dismiss your alarm.
This ensures you're actually out of bed!

Studies show physical activity helps you wake up faster."

[Back] [Select This Mission]
```

**Step 5: Camera Permission (Contextual)**
```
[Permission Wizard appears]
[Clear context message]

"The Mirror Selfie mission needs camera access to verify you're awake.

Your photos are NEVER saved or uploaded - they're analyzed
in real-time and immediately discarded."

[Permission List]
✓ Camera access
  Required for mirror selfie mission

[Grant Permission]
```

**Step 6: Save Your Alarm**
```
[Screen: Create alarm - all fields filled]
[Tooltip pointing to Save button]

"Perfect! Tap Save to activate your alarm."

[Back] [Next]
```

**Step 7: Alarm Permissions (Contextual)**
```
[Permission Wizard appears]
[Clear context message]

"To ring your alarm on time (even if the app is closed),
we need notification permissions.

✓ Notifications - Trigger alarms in background
✓ Exact Alarm - Ring at precise scheduled time

Without these, your alarm won't work!"

[Grant Permissions]
```

**Step 8: Success!**
```
[Celebration Animation: Confetti/checkmark]
[Screen: Alarms list with new alarm]

"🎉 Your first alarm is ready!

Your alarm will ring tomorrow at 7:00 AM.
Complete the Mirror Selfie mission to dismiss it.

You can edit or disable your alarm anytime."

[Got It]
```

**Onboarding Complete:** User is marked as onboarded, tooltips won't show again.

---

### User Experience: Modes Onboarding

#### Step-by-Step Flow

**Step 1: Welcome to Modes**
```
[Screen: Modes list with Sleep and Focus cards]
[Tooltip at top of screen]

"Welcome to Modes! 🌙

Modes help you focus, sleep better, and build healthy habits.
Let's try Sleep mode together."

[Skip] [Start Tour]
```

**Step 2: Tap Sleep Mode**
```
[Spotlight: Sleep mode card highlighted]
[Tooltip with arrow]

"Tap the Sleep card to start winding down for bed.

Sleep mode includes:
• Calming white noise
• Optional app blocking
• Scheduled bedtime reminders"

[Back] [Next]
```

**Step 3: Start Confirmation**
```
[Screen: Mode start confirmation modal]
[Tooltip]

"This shows what will happen during the mode.

White noise will play, and you can stop anytime
(unless strict mode is enabled).

Tap 'Start' when ready!"

[Back] [Next]
```

**Step 4: Notification Permission (Contextual)**
```
[Permission Wizard appears - ONLY if schedule exists]
[Clear context message]

"Sleep mode can notify you when it's time for bed.

We'll send you a gentle reminder at your scheduled
bedtime so you don't forget to wind down."

[Permission List]
✓ Notifications
  For scheduled mode reminders

[Grant Permission] [Skip - I'll start manually]
```

**Step 5: In-Mode Experience**
```
[Screen: Mode session screen with white noise playing]
[Tooltip pointing to white noise controls]

"White noise is playing! 🎵

Tap here to adjust volume or change the sound.
Tap 'Stop' when you're ready to end the session."

[Back] [Next]
```

**Step 6: Introduce App Blocking (Optional)**
```
[Tooltip]

"Want to block distracting apps during your mode?

Edit this mode to enable App Blocking.
(This is optional - skip if you just want a timer!)"

[Skip Feature] [Show Me How]
```

**Step 7: App Blocking Permissions (Contextual - Only if user chooses)**
```
[Screen: Mode settings - app blocker toggle]
[User enables app blocking]
  ↓
[Permission Wizard appears]
[Clear context message]

"App Blocking needs special Android permissions to work:

✓ Usage Access - Detect when you open blocked apps
✓ Notification Listener - Block browser navigation
✓ Accessibility - Intercept app launches

These permissions let WillUp show a block screen
when you try to open distracting apps."

[Grant Permissions] [Cancel - Don't Block Apps]
```

**Step 8: Success!**
```
[Celebration Animation]
[Screen: Modes list]

"🎉 You've completed your first mode!

Modes you'll love:
• Sleep Mode - Wind down with white noise
• Focus Mode - Block distractions while working
• Custom Modes - Create your own routines

Create a new mode anytime with the + button."

[Finish Tour]
```

**Onboarding Complete:** User is marked as onboarded.

---

## Implementation Plan

### Phase 1: Onboarding Framework

#### 1.1 Create Onboarding State Model

**File:** `lib/core/onboarding/models/onboarding_state.dart`

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'onboarding_state.freezed.dart';

@freezed
class OnboardingState with _$OnboardingState {
  const factory OnboardingState({
    @Default(false) bool alarmsCompleted,
    @Default(false) bool modesCompleted,
    OnboardingStep? currentStep,
    @Default(false) bool isActive,
  }) = _OnboardingState;
}

enum OnboardingFeature {
  alarms,
  modes,
}

enum OnboardingStep {
  // Alarms flow
  alarmWelcome,           // Welcome tooltip
  alarmTapFab,            // Point to FAB
  alarmSetTime,           // Set time in create screen
  alarmChooseMission,     // Open mission picker
  alarmSelectMission,     // Select mirror selfie
  alarmGrantCamera,       // Camera permission wizard
  alarmSaveAlarm,         // Tap save button
  alarmGrantNotification, // Notification permission wizard
  alarmSuccess,           // Celebration screen

  // Modes flow
  modeWelcome,            // Welcome tooltip
  modeTapSleepCard,       // Tap sleep mode card
  modeConfirmStart,       // Confirmation modal
  modeGrantNotification,  // Notification permission wizard (if scheduled)
  modeInSession,          // Session screen with white noise
  modeIntroAppBlocker,    // Optional: introduce app blocking
  modeEnableAppBlocker,   // User enables app blocker in settings
  modeGrantAppBlocker,    // App blocker permission wizard
  modeSuccess,            // Celebration screen
}
```

#### 1.2 Create Onboarding Notifier

**File:** `lib/core/onboarding/providers/onboarding_provider.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/core/onboarding/models/onboarding_state.dart';

final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, OnboardingState>(
  (ref) => OnboardingNotifier(),
);

class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier() : super(const OnboardingState()) {
    _loadState();
  }

  static const String _keyAlarmsCompleted = 'onboarding_alarms_completed';
  static const String _keyModesCompleted = 'onboarding_modes_completed';

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    state = state.copyWith(
      alarmsCompleted: prefs.getBool(_keyAlarmsCompleted) ?? false,
      modesCompleted: prefs.getBool(_keyModesCompleted) ?? false,
    );
  }

  Future<void> startOnboarding(OnboardingFeature feature) async {
    final firstStep = feature == OnboardingFeature.alarms
        ? OnboardingStep.alarmWelcome
        : OnboardingStep.modeWelcome;

    state = state.copyWith(
      currentStep: firstStep,
      isActive: true,
    );
  }

  void advanceToNextStep(OnboardingStep nextStep) {
    state = state.copyWith(currentStep: nextStep);
  }

  void skipStep() {
    // Advance to next step in sequence
    // Implementation depends on step flow logic
  }

  Future<void> completeOnboarding(OnboardingFeature feature) async {
    final prefs = await SharedPreferences.getInstance();

    if (feature == OnboardingFeature.alarms) {
      await prefs.setBool(_keyAlarmsCompleted, true);
      state = state.copyWith(
        alarmsCompleted: true,
        currentStep: null,
        isActive: false,
      );
    } else {
      await prefs.setBool(_keyModesCompleted, true);
      state = state.copyWith(
        modesCompleted: true,
        currentStep: null,
        isActive: false,
      );
    }
  }

  Future<void> skipOnboarding(OnboardingFeature feature) async {
    // Same as complete, but different analytics tracking
    await completeOnboarding(feature);
  }

  Future<void> resetOnboarding(OnboardingFeature feature) async {
    final prefs = await SharedPreferences.getInstance();

    if (feature == OnboardingFeature.alarms) {
      await prefs.remove(_keyAlarmsCompleted);
      state = state.copyWith(alarmsCompleted: false);
    } else {
      await prefs.remove(_keyModesCompleted);
      state = state.copyWith(modesCompleted: false);
    }
  }
}
```

#### 1.3 Create Tooltip Widget

**File:** `lib/shared/widgets/onboarding_tooltip.dart`

```dart
import 'package:flutter/material.dart';

enum ArrowDirection {
  top,
  bottom,
  left,
  right,
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
}

class OnboardingTooltip extends StatelessWidget {
  const OnboardingTooltip({
    super.key,
    required this.message,
    required this.targetKey,
    this.title,
    this.arrowDirection = ArrowDirection.bottom,
    this.onNext,
    this.onSkip,
    this.onBack,
    this.showBackButton = false,
    this.nextButtonLabel = 'Next',
    this.skipButtonLabel = 'Skip',
  });

  final String message;
  final String? title;
  final GlobalKey targetKey;
  final ArrowDirection arrowDirection;
  final VoidCallback? onNext;
  final VoidCallback? onSkip;
  final VoidCallback? onBack;
  final bool showBackButton;
  final String nextButtonLabel;
  final String skipButtonLabel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Dimmed overlay
        _buildDimmedOverlay(context),

        // Spotlight on target widget
        _buildSpotlight(context),

        // Tooltip card with arrow
        _buildTooltipCard(context),

        // Action buttons
        _buildActionButtons(context),
      ],
    );
  }

  Widget _buildDimmedOverlay(BuildContext context) {
    return GestureDetector(
      onTap: () {}, // Prevent taps through overlay
      child: Container(
        color: Colors.black.withOpacity(0.7),
      ),
    );
  }

  Widget _buildSpotlight(BuildContext context) {
    final RenderBox? renderBox =
        targetKey.currentContext?.findRenderObject() as RenderBox?;

    if (renderBox == null) return const SizedBox.shrink();

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    return Positioned(
      left: position.dx - 8,
      top: position.dy - 8,
      child: Container(
        width: size.width + 16,
        height: size.height + 16,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTooltipCard(BuildContext context) {
    final theme = Theme.of(context);

    // Calculate position based on target and arrow direction
    final RenderBox? renderBox =
        targetKey.currentContext?.findRenderObject() as RenderBox?;

    if (renderBox == null) return const SizedBox.shrink();

    final targetPosition = renderBox.localToGlobal(Offset.zero);
    final targetSize = renderBox.size;

    // Position tooltip based on arrow direction
    double? left, right, top, bottom;

    switch (arrowDirection) {
      case ArrowDirection.bottom:
        left = targetPosition.dx;
        top = targetPosition.dy + targetSize.height + 20;
        break;
      case ArrowDirection.top:
        left = targetPosition.dx;
        bottom = MediaQuery.of(context).size.height - targetPosition.dy + 20;
        break;
      case ArrowDirection.bottomRight:
        right = MediaQuery.of(context).size.width - targetPosition.dx - targetSize.width;
        top = targetPosition.dy + targetSize.height + 20;
        break;
      // ... other directions
      default:
        left = 20;
        top = targetPosition.dy + targetSize.height + 20;
    }

    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Material(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (title != null) const SizedBox(height: 8),
                Text(
                  message,
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Positioned(
      left: 20,
      right: 20,
      bottom: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (showBackButton && onBack != null)
            TextButton(
              onPressed: onBack,
              child: const Text('Back'),
            )
          else if (onSkip != null)
            TextButton(
              onPressed: onSkip,
              child: Text(skipButtonLabel),
            )
          else
            const SizedBox.shrink(),

          if (onNext != null)
            ElevatedButton(
              onPressed: onNext,
              child: Text(nextButtonLabel),
            ),
        ],
      ),
    );
  }
}
```

---

### Phase 2: Modify Alarms Page

#### 2.1 Remove Current Permission Setup

**File:** `lib/features/alarm/presentation/alarms_page.dart`

**Changes:**
1. Remove `hasAllAlarmPermissionsProvider` check (lines 159-188)
2. Remove `_buildPermissionSetup()` method (lines 251-285)
3. Remove `_showPermissionModal()` method (lines 287-320)
4. Always show alarms list, even if permissions not granted

**New Build Method:**
```dart
@override
Widget build(BuildContext context) {
  final alarmsAsync = ref.watch(alarmsProvider);
  final onboardingState = ref.watch(onboardingProvider);
  final hasFullScreenPermission = ref.watch(hasFullScreenPermissionProvider);

  return Scaffold(
    appBar: AppBar(
      title: const Text('Alarms'),
    ),
    body: SafeArea(
      child: Stack(
        children: [
          // Main content - always show
          _buildAlarmsList(context, alarmsAsync, hasFullScreenPermission),

          // Onboarding overlay - only if not completed and no alarms
          if (!onboardingState.alarmsCompleted)
            alarmsAsync.when(
              data: (alarms) {
                if (alarms.isEmpty && !onboardingState.isActive) {
                  // Auto-start onboarding for first-time users
                  Future.microtask(() {
                    ref.read(onboardingProvider.notifier)
                        .startOnboarding(OnboardingFeature.alarms);
                  });
                }
                return _buildOnboardingOverlay(context, onboardingState);
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
        ],
      ),
    ),
    floatingActionButton: FloatingActionButton(
      key: _fabKey,
      onPressed: _createAlarm,
      child: const Icon(Icons.add),
    ),
  );
}
```

#### 2.2 Add Onboarding Overlay

```dart
Widget _buildOnboardingOverlay(
  BuildContext context,
  OnboardingState state,
) {
  if (!state.isActive || state.currentStep == null) {
    return const SizedBox.shrink();
  }

  switch (state.currentStep!) {
    case OnboardingStep.alarmWelcome:
      return OnboardingTooltip(
        targetKey: _fabKey,
        title: 'Welcome to Alarms! 👋',
        message: 'Tap here to create your first alarm.',
        arrowDirection: ArrowDirection.bottomRight,
        onNext: () {
          ref.read(onboardingProvider.notifier)
              .advanceToNextStep(OnboardingStep.alarmTapFab);
          _createAlarm();
        },
        onSkip: () {
          ref.read(onboardingProvider.notifier)
              .skipOnboarding(OnboardingFeature.alarms);
        },
      );

    // ... other steps handled in create alarm screen

    default:
      return const SizedBox.shrink();
  }
}
```

#### 2.3 Modify Create Alarm Flow

**File:** `lib/features/alarm/presentation/create_alarm_screen.dart`

Add onboarding tooltips for:
- Setting time
- Choosing mission
- Saving alarm

Trigger permission requests contextually:
- Camera permission when mission selected
- Notification permission when alarm saved

---

### Phase 3: Modify Modes Page

#### 3.1 Remove Current Permission Setup

**File:** `lib/features/modes/presentation/modes_page.dart`

**Changes:**
1. Remove `hasAllModesPermissionsProvider` check (lines 338-363)
2. Remove `_buildPermissionSetup()` method (lines 376-410)
3. Remove `_showPermissionModal()` method (lines 413-445)
4. Always show modes list

**New Build Method:**
```dart
@override
Widget build(BuildContext context) {
  final modes = ref.watch(modesProvider);
  final onboardingState = ref.watch(onboardingProvider);

  return Scaffold(
    body: Stack(
      children: [
        // Main content - always show
        _buildModesList(modes),

        // Onboarding overlay
        if (!onboardingState.modesCompleted)
          _buildOnboardingOverlay(context, onboardingState),
      ],
    ),
  );
}
```

#### 3.2 Add Onboarding Overlay

```dart
Widget _buildOnboardingOverlay(
  BuildContext context,
  OnboardingState state,
) {
  if (!state.isActive || state.currentStep == null) {
    return const SizedBox.shrink();
  }

  switch (state.currentStep!) {
    case OnboardingStep.modeWelcome:
      return OnboardingTooltip(
        targetKey: _sleepModeCardKey,
        title: 'Welcome to Modes! 🌙',
        message: 'Modes help you focus, sleep better, and build healthy habits.\n\nLet\'s try Sleep mode together.',
        arrowDirection: ArrowDirection.top,
        onNext: () {
          ref.read(onboardingProvider.notifier)
              .advanceToNextStep(OnboardingStep.modeTapSleepCard);
        },
        onSkip: () {
          ref.read(onboardingProvider.notifier)
              .skipOnboarding(OnboardingFeature.modes);
        },
      );

    case OnboardingStep.modeTapSleepCard:
      return OnboardingTooltip(
        targetKey: _sleepModeCardKey,
        message: 'Tap the Sleep card to start winding down for bed.\n\nSleep mode includes calming white noise and optional app blocking.',
        arrowDirection: ArrowDirection.top,
        showBackButton: true,
        onBack: () {
          ref.read(onboardingProvider.notifier)
              .advanceToNextStep(OnboardingStep.modeWelcome);
        },
        nextButtonLabel: 'Tap Card',
        onNext: () {
          // User will tap the card, which advances to next step
        },
      );

    // ... other steps

    default:
      return const SizedBox.shrink();
  }
}
```

---

### Phase 4: Contextual Permission Requests

#### 4.1 Notification Permission for Alarms

**Trigger:** When user saves their first alarm

**Location:** `lib/features/alarm/presentation/create_alarm_screen.dart`

```dart
Future<void> _saveAlarm() async {
  // Validate alarm fields...

  // Check if this is first alarm
  final alarms = await ref.read(alarmsProvider.future);
  final isFirstAlarm = alarms.isEmpty;

  // Request notification permissions
  final service = ref.read(permissionServiceProvider);
  final snapshot = await service.checkPermissions(
    PermissionKeys.basicAlarmPermissions,
  );

  if (!snapshot.allGranted && mounted) {
    // Advance onboarding if active
    final onboarding = ref.read(onboardingProvider);
    if (onboarding.isActive) {
      ref.read(onboardingProvider.notifier)
          .advanceToNextStep(OnboardingStep.alarmGrantNotification);
    }

    final granted = await showPermissionWizard(
      context: context,
      steps: scheduledModePermissionSteps,
      initialSnapshot: snapshot,
      headerMessage: isFirstAlarm
          ? "To ring your alarm on time (even if the app is closed), we need notification permissions."
          : null,
      requestPermissions: service.requestPermissions,
      loadPermissions: () => service.checkPermissions(
        PermissionKeys.basicAlarmPermissions,
      ),
    );

    if (granted != true) {
      // User denied - show error
      if (mounted) {
        showReplacingSnackBar(
          context,
          const SnackBar(
            content: Text('Notification permission required for alarms to work'),
          ),
        );
      }
      return;
    }
  }

  // Save alarm...

  // If onboarding active, advance to success
  final onboarding = ref.read(onboardingProvider);
  if (onboarding.isActive) {
    ref.read(onboardingProvider.notifier)
        .advanceToNextStep(OnboardingStep.alarmSuccess);
  }
}
```

#### 4.2 Camera Permission for Missions

**Trigger:** When user selects mirror selfie mission

**Location:** `lib/features/missions/presentation/mission_selection_page.dart`

```dart
Future<void> _selectMission(Mission mission) async {
  if (mission.type == MissionType.mirrorSelfie) {
    // Request camera permission
    final service = ref.read(permissionServiceProvider);
    final snapshot = await service.checkPermissions([PermissionKeys.camera]);

    if (!snapshot.allGranted && mounted) {
      // Advance onboarding if active
      final onboarding = ref.read(onboardingProvider);
      if (onboarding.isActive) {
        ref.read(onboardingProvider.notifier)
            .advanceToNextStep(OnboardingStep.alarmGrantCamera);
      }

      final granted = await showPermissionWizard(
        context: context,
        steps: cameraPermissionSteps,
        initialSnapshot: snapshot,
        headerMessage: "The Mirror Selfie mission needs camera access to verify you're awake.\n\nYour photos are NEVER saved or uploaded.",
        requestPermissions: service.requestPermissions,
        loadPermissions: () => service.checkPermissions([PermissionKeys.camera]),
      );

      if (granted != true) return;
    }
  }

  // Select mission and return...
}
```

#### 4.3 App Blocker Permissions for Modes

**Trigger:** When user enables app blocking in mode settings

**Location:** `lib/features/modes/presentation/mode_setting_screen.dart`

```dart
Future<void> _toggleAppBlocker(bool enabled) async {
  if (enabled) {
    // Request app blocker permissions
    final service = ref.read(permissionServiceProvider);
    final snapshot = await service.checkPermissions(
      PermissionKeys.appBlockerPermissions,
    );

    if (!snapshot.allGranted && mounted) {
      // Advance onboarding if active
      final onboarding = ref.read(onboardingProvider);
      if (onboarding.isActive) {
        ref.read(onboardingProvider.notifier)
            .advanceToNextStep(OnboardingStep.modeGrantAppBlocker);
      }

      final granted = await showPermissionWizard(
        context: context,
        steps: appBlockerPermissionSteps,
        initialSnapshot: snapshot,
        headerMessage: "App Blocking needs special Android permissions:\n\n" +
                       "• Usage Access - Detect when you open blocked apps\n" +
                       "• Notification Listener - Block browser navigation\n" +
                       "• Accessibility - Intercept app launches",
        requestPermissions: service.requestPermissions,
        loadPermissions: () => service.checkPermissions(
          PermissionKeys.appBlockerPermissions,
        ),
      );

      if (granted != true) {
        // User denied - don't enable app blocker
        return;
      }
    }
  }

  // Update mode with app blocker enabled/disabled
  setState(() {
    _draft = _draft.copyWith(
      appBlocker: _draft.appBlocker.copyWith(enabled: enabled),
    );
  });
}
```

---

## Migration Roadmap

### Week 1: Foundation
**Goal:** Build onboarding infrastructure

- [ ] Create `OnboardingState` model with Freezed
- [ ] Create `OnboardingNotifier` with SharedPreferences persistence
- [ ] Create `OnboardingTooltip` widget with spotlight effect
- [ ] Add "Restart Tutorial" option in settings
- [ ] Write unit tests for onboarding state management

**Deliverables:**
- `lib/core/onboarding/models/onboarding_state.dart`
- `lib/core/onboarding/providers/onboarding_provider.dart`
- `lib/shared/widgets/onboarding_tooltip.dart`
- Tests: `test/core/onboarding/onboarding_test.dart`

---

### Week 2: Alarms Onboarding
**Goal:** Remove permission blocks, add guided alarms flow

**Day 1-2: Remove Permission Blocks**
- [ ] Remove `hasAllAlarmPermissionsProvider` check from alarms page
- [ ] Remove `_buildPermissionSetup()` method
- [ ] Always show alarms list
- [ ] Test: Empty alarms list shows correctly without permission wizard

**Day 3-4: Add Onboarding Tooltips**
- [ ] Add onboarding overlay to alarms page
- [ ] Implement welcome tooltip
- [ ] Implement FAB tooltip
- [ ] Implement create alarm screen tooltips
- [ ] Test: Tooltips show in correct sequence

**Day 5: Contextual Permissions**
- [ ] Move notification permission request to alarm save
- [ ] Add contextual message for first alarm
- [ ] Integrate with onboarding flow
- [ ] Test: Permission wizard shows with onboarding context

**Day 6-7: Success Screen & Polish**
- [ ] Add celebration screen after first alarm created
- [ ] Add animations (fade, bounce)
- [ ] Add progress indicator (Step 1 of 6)
- [ ] Test: Complete onboarding flow end-to-end
- [ ] Fix bugs and edge cases

**Deliverables:**
- Modified `lib/features/alarm/presentation/alarms_page.dart`
- Modified `lib/features/alarm/presentation/create_alarm_screen.dart`
- Success screen: `lib/features/alarm/presentation/onboarding_success_screen.dart`

---

### Week 3: Modes Onboarding
**Goal:** Remove permission blocks, add guided modes flow

**Day 1-2: Remove Permission Blocks**
- [ ] Remove `hasAllModesPermissionsProvider` check from modes page
- [ ] Remove `_buildPermissionSetup()` method
- [ ] Always show modes list
- [ ] Test: Modes list shows correctly without permission wizard

**Day 3-4: Add Onboarding Tooltips**
- [ ] Add onboarding overlay to modes page
- [ ] Implement welcome tooltip
- [ ] Implement sleep mode card tooltip
- [ ] Implement confirmation modal tooltip
- [ ] Implement in-session screen tooltips
- [ ] Test: Tooltips show in correct sequence

**Day 5: Contextual Permissions**
- [ ] Keep notification permission request in mode settings (already done)
- [ ] Move app blocker permissions to app blocker toggle
- [ ] Add contextual messages for each permission
- [ ] Integrate with onboarding flow
- [ ] Test: Permission wizards show with onboarding context

**Day 6-7: Success Screen & Polish**
- [ ] Add celebration screen after first mode completed
- [ ] Add optional app blocker introduction tooltip
- [ ] Add animations
- [ ] Test: Complete onboarding flow end-to-end
- [ ] Fix bugs and edge cases

**Deliverables:**
- Modified `lib/features/modes/presentation/modes_page.dart`
- Modified `lib/features/modes/presentation/mode_setting_screen.dart`
- Success screen: `lib/features/modes/presentation/onboarding_success_screen.dart`

---

### Week 4: Polish & Testing
**Goal:** Refinement, edge cases, analytics

**Day 1-2: Edge Cases**
- [ ] Handle app killed mid-onboarding (resume on restart)
- [ ] Handle permission permanently denied
- [ ] Handle user skips onboarding then tries to use feature
- [ ] Handle onboarding on tablets/large screens
- [ ] Handle slow animations on low-end devices

**Day 3: Analytics**
- [ ] Track onboarding start events
- [ ] Track onboarding completion rate
- [ ] Track permission grant/deny rates
- [ ] Track step drop-off points
- [ ] Add analytics to identify friction points

**Day 4-5: User Testing**
- [ ] Internal testing with team
- [ ] Beta testing with 10-20 users
- [ ] Collect feedback on tooltip clarity
- [ ] Measure completion rates
- [ ] Iterate based on feedback

**Day 6-7: Final Polish**
- [ ] Refine animations timing
- [ ] Improve tooltip copy based on feedback
- [ ] Add accessibility labels for screen readers
- [ ] Final QA pass
- [ ] Prepare release notes

**Deliverables:**
- Analytics dashboard
- Bug fixes
- Documentation: User testing results
- Release notes

---

## Technical Specifications

### Onboarding State Persistence

**Storage:** SharedPreferences

**Keys:**
- `onboarding_alarms_completed`: bool
- `onboarding_modes_completed`: bool

**Migration Strategy:**
Existing users who already completed old onboarding:
```dart
Future<void> migrateExistingOnboarding() async {
  final prefs = await SharedPreferences.getInstance();

  // Check old onboarding flags
  final oldAlarmOnboarding = prefs.getBool('permission_onboarding_alarm') ?? false;
  final oldModesOnboarding = prefs.getBool('permission_onboarding_appBlocker') ?? false;

  // Migrate to new flags
  if (oldAlarmOnboarding) {
    await prefs.setBool('onboarding_alarms_completed', true);
  }

  if (oldModesOnboarding) {
    await prefs.setBool('onboarding_modes_completed', true);
  }
}
```

### Tooltip Positioning Algorithm

**Challenge:** Position tooltip so it doesn't overlap target or go off-screen

**Algorithm:**
```dart
Offset calculateTooltipPosition(
  GlobalKey targetKey,
  Size tooltipSize,
  ArrowDirection preferredDirection,
) {
  final RenderBox renderBox = targetKey.currentContext!.findRenderObject() as RenderBox;
  final targetPosition = renderBox.localToGlobal(Offset.zero);
  final targetSize = renderBox.size;
  final screenSize = MediaQuery.of(context).size;

  // Calculate preferred position
  Offset position;
  switch (preferredDirection) {
    case ArrowDirection.bottom:
      position = Offset(
        targetPosition.dx + (targetSize.width - tooltipSize.width) / 2,
        targetPosition.dy + targetSize.height + 20,
      );
      break;
    // ... other directions
  }

  // Adjust if tooltip goes off-screen
  if (position.dx < 20) {
    position = Offset(20, position.dy);
  }
  if (position.dx + tooltipSize.width > screenSize.width - 20) {
    position = Offset(screenSize.width - tooltipSize.width - 20, position.dy);
  }
  if (position.dy + tooltipSize.height > screenSize.height - 100) {
    // Flip to top
    position = Offset(
      position.dx,
      targetPosition.dy - tooltipSize.height - 20,
    );
  }

  return position;
}
```

### Animation Specifications

**Tooltip Appearance:**
- Duration: 300ms
- Curve: easeOutCubic
- Fade in: 0.0 → 1.0 opacity
- Scale: 0.9 → 1.0

**Spotlight Pulse:**
- Duration: 2000ms
- Repeat: Infinite
- Curve: easeInOut
- Scale: 1.0 → 1.05 → 1.0

**Success Confetti:**
- Duration: 1500ms
- Particles: 50
- Colors: Primary, secondary, accent
- Gravity: 9.8 m/s²

---

## Success Metrics

### Onboarding Completion Rate
**Target:** 70% of new users complete onboarding

**Measurement:**
```dart
Completion Rate = (Users who complete onboarding) / (Users who start onboarding)
```

**Current Baseline:** Unknown (no guided onboarding exists)

### Permission Grant Rate
**Target:** 85% of users grant required permissions during onboarding

**Measurement:**
```dart
Grant Rate = (Users who grant all permissions) / (Users who see permission wizard)
```

**Current Baseline:** Unknown

### Feature Discovery Rate
**Target:** 60% of users try app blocking within first week

**Measurement:**
```dart
Discovery Rate = (Users who enable app blocker) / (Total users)
```

**Current Baseline:** Unknown

### Time to First Alarm/Mode
**Target:** <2 minutes from app install to first alarm/mode created

**Measurement:**
```dart
Time to First Value = (Timestamp of first alarm/mode) - (App install timestamp)
```

**Current Baseline:** Unknown

### Drop-off Points
**Track:** Which onboarding step has highest abandonment

**Action:** Improve copy, simplify step, or remove if unnecessary

---

## Rollback Plan

If onboarding causes issues or metrics decline:

### Phase 1: Feature Flag
Add feature flag to enable/disable new onboarding:
```dart
final useNewOnboarding = RemoteConfig.getBool('use_new_onboarding');

if (useNewOnboarding) {
  // Show new guided onboarding
} else {
  // Fall back to old permission setup screen
}
```

### Phase 2: A/B Test
Split users 50/50 between old and new onboarding:
```dart
final variant = ABTest.getVariant('onboarding_experiment');

if (variant == 'new') {
  // Show new guided onboarding
} else {
  // Show old permission setup
}
```

Compare metrics after 1 week:
- Onboarding completion rate
- Permission grant rate
- Day 7 retention
- First-time user experience ratings

### Phase 3: Gradual Rollout
If A/B test succeeds, gradually increase new onboarding percentage:
- Week 1: 10% of users
- Week 2: 25% of users
- Week 3: 50% of users
- Week 4: 100% of users

Monitor metrics at each stage, rollback if issues detected.

---

## Open Questions

1. **Tooltip Skip Behavior**
   - If user skips onboarding, should we show a simplified version later?
   - Or mark them as "experienced" and never show tooltips again?

2. **Onboarding on Different Screen Sizes**
   - How do tooltips adapt to tablets?
   - Should we disable onboarding on tablets and use a different approach?

3. **Accessibility**
   - How do screen readers interact with spotlight overlays?
   - Should we provide a non-visual onboarding alternative?

4. **Onboarding for Existing Users**
   - Should existing users see the new onboarding when they update?
   - Or only show to new users after this version?

5. **Permission Denial Handling**
   - If user denies camera permission, can they still use other mission types?
   - Should we suggest alternative missions when permissions denied?

---

## Appendix

### Related Files

**Onboarding:**
- `lib/core/onboarding/models/onboarding_state.dart`
- `lib/core/onboarding/providers/onboarding_provider.dart`
- `lib/shared/widgets/onboarding_tooltip.dart`

**Alarms:**
- `lib/features/alarm/presentation/alarms_page.dart`
- `lib/features/alarm/presentation/create_alarm_screen.dart`
- `lib/features/alarm/providers/alarm_permissions_provider.dart`

**Modes:**
- `lib/features/modes/presentation/modes_page.dart`
- `lib/features/modes/presentation/mode_setting_screen.dart`
- `lib/features/modes/providers/modes_permissions_provider.dart`

**Permissions:**
- `lib/core/permissions/permission_keys.dart`
- `lib/core/permissions/permission_service.dart`
- `lib/core/permissions/permission_provider.dart`
- `lib/shared/permissions/widgets/permission_wizard.dart`

### References

- [Android Permissions Best Practices](https://developer.android.com/training/permissions/requesting)
- [Material Design: Onboarding](https://material.io/design/communication/onboarding.html)
- [iOS Human Interface Guidelines: Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)

---

**Document Version:** 1.0
**Last Updated:** 2026-01-01
**Authors:** Claude (AI Assistant)
**Stakeholders:** WillUp Development Team
