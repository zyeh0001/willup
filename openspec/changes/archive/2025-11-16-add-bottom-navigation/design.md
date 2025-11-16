# Design: Bottom Navigation with Modular Permission System

## Context

The current HomeScreen serves as a temporary landing page with feature cards and a full-screen permission banner. This needs to be replaced with bottom navigation, making Alarms the home page. The full-screen permission check from HomeScreen needs to be migrated, but it should be designed for easy removal when the future onboarding flow is implemented.

## Goals

1. **Primary Goal**: Add bottom navigation with Alarms, Modes, and Settings tabs
2. **Secondary Goal**: Migrate full-screen permission banner from HomeScreen to AlarmsPage
3. **Future-Proof Goal**: Design permission logic as modular components for easy migration to onboarding

## Non-Goals

- Implementing the full onboarding flow (future work)
- Changing the existing alarm permission wizard system
- Modifying mission execution or mode session flows

## Architecture Decisions

### Decision 1: Use StatefulShellRoute for Bottom Navigation

**What:** Implement bottom navigation using go_router's `StatefulShellRoute` with three branches.

**Why:**
- Preserves tab state when switching between pages
- Maintains scroll position on each tab
- Standard pattern for Flutter bottom navigation with go_router
- Keeps mission execution, alarm ringing, and mode sessions as separate top-level routes (no bottom nav)

**UI Design Reference:** Clean, minimal style inspired by the reference alarm app screenshot
- Icon + label below (vertical layout)
- Dark theme with subtle inactive icons
- Primary color for active tab
- No background color or indicator (clean, flat design)
- Equal spacing between tabs

**Implementation:**
```dart
StatefulShellRoute.indexedStack(
  builder: (context, state, navigationShell) {
    return ScaffoldWithNavBar(navigationShell: navigationShell);
  },
  branches: [
    StatefulShellBranch(routes: [GoRoute(path: '/alarms', ...)]),
    StatefulShellBranch(routes: [GoRoute(path: '/modes', ...)]),
    StatefulShellBranch(routes: [GoRoute(path: '/settings', ...)]),
  ],
)

// ScaffoldWithNavBar implementation
// IMPORTANT: Use theme colors exclusively - NO hardcoded colors
BottomNavigationBar(
  type: BottomNavigationBarType.fixed, // Keeps icons stable
  backgroundColor: Theme.of(context).scaffoldBackgroundColor, // Theme-based background
  selectedItemColor: Theme.of(context).colorScheme.primary, // Active tab from theme
  unselectedItemColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Theme-based muted
  selectedFontSize: 12,
  unselectedFontSize: 12,
  elevation: 0, // Flat design, no shadow
  items: [
    BottomNavigationBarItem(
      icon: Icon(Icons.alarm),
      label: 'Alarm',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.tune), // Modes icon
      label: 'Modes',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.settings),
      label: 'Setting',
    ),
  ],
)
```

**Note:** Based on the reference screenshot, we'll adapt this to 3 tabs (Alarms, Modes, Settings) instead of 5, keeping the same clean aesthetic.

**Theme Color Usage (Critical Requirement):**
All colors MUST be derived from `Theme.of(context)` - **NO hardcoded colors allowed**:
- ✅ `theme.colorScheme.primary` (active tab)
- ✅ `theme.colorScheme.onSurface.withOpacity(0.6)` (inactive tabs)
- ✅ `theme.scaffoldBackgroundColor` (background)
- ❌ ~~`Colors.black`~~ (hardcoded - not allowed)
- ❌ ~~`Colors.grey[600]`~~ (hardcoded - not allowed)
- ❌ ~~`Colors.orange`~~ (hardcoded - not allowed)

**Why:**
- Ensures consistency with app theme across all screens
- Allows easy theme switching in future (light mode, custom themes)
- Follows Flutter/Material Design best practices
- Makes UI maintainable and scalable

**Alternatives Considered:**
- Custom bottom nav with manual state management → Rejected: More complex, reinventing the wheel
- Single route with PageView → Rejected: Doesn't integrate well with go_router
- Material 3 NavigationBar → Rejected: Reference uses classic BottomNavigationBar style
- Hardcoded colors → Rejected: Violates theme consistency requirement

---

### Decision 2: Modular Permission Service Design

**What:** Extract full-screen permission logic into three separate, decoupled components:
1. **FullScreenPermissionService** - Core business logic (no UI)
2. **Riverpod Providers** - Reactive state management
3. **FullScreenPermissionBanner** - Reusable UI widget

**Why:**
- **Decoupling:** Permission logic is independent of alarm feature
- **Reusability:** Banner can be used on any page (not just AlarmsPage)
- **Testability:** Service can be tested without UI dependencies
- **Migration-Ready:** Easy to move entire system to onboarding module later
- **Single Responsibility:** Each component has one clear purpose

**Architecture Diagram:**
```
┌─────────────────────────────────────┐
│   AlarmsPage (Presentation)        │
│   - Watches hasFullScreenPermission │
│   - Renders banner conditionally    │
└────────────┬────────────────────────┘
             │ watches
             ↓
┌─────────────────────────────────────┐
│  hasFullScreenPermissionProvider    │
│  (Riverpod StateProvider)           │
│  - Reactive permission state        │
└────────────┬────────────────────────┘
             │ uses
             ↓
┌─────────────────────────────────────┐
│  FullScreenPermissionService        │
│  (Core Service - No UI)             │
│  - checkFullScreenPermission()      │
│  - requestFullScreenPermission()    │
└────────────┬────────────────────────┘
             │ calls
             ↓
┌─────────────────────────────────────┐
│  MethodChannel (Platform)           │
│  'com.example.willup/alarm'         │
└─────────────────────────────────────┘
```

**Component Responsibilities:**

#### FullScreenPermissionService
```dart
// lib/core/services/full_screen_permission_service.dart
class FullScreenPermissionService {
  static const platform = MethodChannel('com.example.willup/alarm');

  Future<bool> checkFullScreenPermission() async {
    // Platform-specific check (Android)
  }

  Future<void> requestFullScreenPermission() async {
    // Open system settings
  }
}
```
- **Location:** `lib/core/services/` (not alarm-specific)
- **Dependencies:** Only Flutter MethodChannel
- **State:** Stateless (no instance variables)
- **Future Migration:** Move entire file to `lib/features/onboarding/services/`

#### Riverpod Providers
```dart
// In same file as service
final fullScreenPermissionServiceProvider = Provider<FullScreenPermissionService>((ref) {
  return FullScreenPermissionService();
});

final hasFullScreenPermissionProvider = StateProvider<bool>((ref) {
  return true; // Default optimistic
});
```
- **Purpose:** Reactive state management
- **Benefit:** Any page can watch/update permission state
- **Future Migration:** Delete providers, use onboarding state instead

#### FullScreenPermissionBanner Widget
```dart
// lib/shared/widgets/full_screen_permission_banner.dart
class FullScreenPermissionBanner extends StatelessWidget {
  final VoidCallback onRequestPermission;

  const FullScreenPermissionBanner({required this.onRequestPermission});

  @override
  Widget build(BuildContext context) {
    // Orange banner UI (same as HomeScreen)
  }
}
```
- **Location:** `lib/shared/widgets/` (reusable)
- **Dependencies:** None (callback pattern)
- **Future Migration:** Delete file, onboarding handles UI

**Alternatives Considered:**
- Keep logic in AlarmsPage → Rejected: Hard to remove later, couples permission to alarm feature
- Use existing permission_provider system → Rejected: That system is for alarm-specific permissions (camera, notification), this is Android full-screen permission

---

### Decision 3: Remove Back Buttons from Top-Level Pages

**What:** Remove `leading` IconButton from AlarmsPage, ModesPage, and SettingsScreen app bars.

**Why:**
- Top-level navigation pages should not have back buttons
- Bottom navigation is the primary navigation method
- Prevents confusing "back to where?" UX

**Implementation:**
```dart
// Before
AppBar(
  leading: IconButton(icon: Icon(Icons.arrow_back), onPressed: () => context.go('/')),
  title: Text('Alarms'),
)

// After
AppBar(
  title: Text('Alarms'),
  // No leading - automatic behavior within StatefulShellRoute
)
```

---

### Decision 4: Redirect All '/' Routes to '/alarms'

**What:** Replace all `context.go('/')` calls with `context.go('/alarms')` throughout codebase.

**Why:**
- HomeScreen route (`/`) is being removed
- Alarms is the new home page
- Prevents navigation errors

**Locations:**
- Mission success screen → Alarms
- Alarm ringing screen → Alarms (on dismiss)
- Mode session screen → Alarms (on exit)
- Mission page → Alarms (on close)

**Note:** This is a simple find-replace operation (8 code locations + 2 documentation files).

---

## Migration Path to Onboarding

When the onboarding flow is implemented, here's how to remove the permission banner:

### Step 1: Remove from AlarmsPage
```dart
// Delete these lines:
final hasPermission = ref.watch(hasFullScreenPermissionProvider);
if (!hasPermission) {
  FullScreenPermissionBanner(...)
}
```

### Step 2: Delete Shared Files
- Delete `lib/shared/widgets/full_screen_permission_banner.dart`
- Delete `lib/core/services/full_screen_permission_service.dart`

### Step 3: Move to Onboarding
- Move service logic to `lib/features/onboarding/services/`
- Integrate into multi-step onboarding wizard
- Use onboarding state providers instead

**Estimated Effort:** 30 minutes (easy removal because of modular design)

---

## Risks & Mitigations

### Risk 1: Two Permission Systems Running Simultaneously
**Risk:** Full-screen permission banner + existing alarm permission wizard might confuse users.

**Mitigation:**
- Banner is non-blocking (shows at top, doesn't prevent list usage)
- Banner is Android-specific (iOS users won't see it)
- Banner is temporary (will be removed in onboarding)
- Different visual style (orange banner vs. full-screen modal)

**Impact:** Low - Different use cases (system permission vs. app permissions)

---

### Risk 2: StatefulShellRoute State Management
**Risk:** Tab state might not persist correctly, or navigation might break.

**Mitigation:**
- Use `StatefulShellRoute.indexedStack` (recommended pattern)
- Test thoroughly: tab switching, scroll position, navigation
- Follow go_router best practices

**Impact:** Low - Well-documented pattern

---

### Risk 3: Forgetting to Remove Permission Banner Later
**Risk:** Modular code might be forgotten when onboarding is implemented.

**Mitigation:**
- Add TODO comments in code: `// TODO: Remove when onboarding implemented`
- Document in CLAUDE.md that permission banner is temporary
- File naming makes it obvious (`full_screen_permission_*` files to delete)

**Impact:** Low - Easy to find and remove

---

## Open Questions

1. **Should ModesPage also show the full-screen permission banner?**
   - Decision: No, only on AlarmsPage for now (alarms require this permission most)
   - Rationale: Banner is temporary, keep it minimal

2. **Should we add permission check to app startup (main.dart)?**
   - Decision: No, check only when AlarmsPage is displayed
   - Rationale: Lazy loading, don't slow down startup

3. **What if user dismisses banner permanently?**
   - Decision: Don't implement dismissal for now (banner is temporary)
   - Rationale: Onboarding will handle this properly

---

## Success Criteria

### Functional Requirements
- ✅ Bottom navigation works on Alarms, Modes, Settings pages
- ✅ Tab state persists when switching between tabs
- ✅ Full-screen permission banner appears on AlarmsPage when permission missing
- ✅ Mission execution, alarm ringing, mode sessions have no bottom nav
- ✅ All `'/'` routes redirect to `'/alarms'`

### Non-Functional Requirements
- ✅ Permission service is modular and easy to delete
- ✅ Banner widget is reusable across any page
- ✅ Code follows feature-first architecture
- ✅ No alarm-specific logic in shared permission code

### Testing Validation
- Unit test: FullScreenPermissionService methods
- Widget test: FullScreenPermissionBanner rendering
- Integration test: Bottom navigation tab switching
- Integration test: Permission banner shows/hides correctly

---

## Implementation Order

1. **Phase 1: Bottom Navigation** (tasks 1-2)
   - Create ScaffoldWithNavBar
   - Update router with StatefulShellRoute

2. **Phase 2: Permission System** (task 3)
   - Create FullScreenPermissionService
   - Create Riverpod providers
   - Extract FullScreenPermissionBanner widget
   - Integrate into AlarmsPage

3. **Phase 3: Cleanup** (tasks 4-6)
   - Remove back buttons
   - Redirect home routes
   - Delete HomeScreen

4. **Phase 4: Testing & Docs** (tasks 7-9)
   - Test all navigation flows
   - Update documentation

---

## References

- Flutter go_router StatefulShellRoute: https://pub.dev/documentation/go_router/latest/go_router/StatefulShellRoute-class.html
- Riverpod State Management: https://riverpod.dev/docs/concepts/providers
- Material Design Bottom Navigation: https://m3.material.io/components/navigation-bar/overview
