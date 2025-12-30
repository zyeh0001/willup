# Theme Update Plan

## Executive Summary

Restructure the app's theme system to support both light and dark modes using Flutter's theme extension system, while maintaining backward compatibility and ensuring type-safe color access across the entire codebase.

---

## Current State Analysis

### Current Architecture
- **Theme Definition**: `lib/app/theme/dark_theme.dart`
- **Color System**: Static `AppColors` class with hardcoded dark theme colors
- **Usage Pattern**: Mixed approach
  - Some files use `AppColors.textPrimary` directly
  - Some files use `Theme.of(context).colorScheme.primary`
  - Inconsistent color access patterns across features

### Problems with Current Approach
1. ❌ **Not theme-aware**: `AppColors` is static and doesn't respond to theme changes
2. ❌ **No light mode support**: Hardcoded dark colors only
3. ❌ **Inconsistent usage**: Mix of direct AppColors access and Theme.of(context)
4. ❌ **Difficult to maintain**: Adding light mode would require conditional logic everywhere
5. ❌ **Risk of errors**: Easy to accidentally use dark colors in light mode

---

## Proposed Architecture

### Theme Extension System (Recommended Approach)

```
lib/app/theme/
├── color_palette.dart          # Abstract color palette + implementations
├── dark_theme.dart             # Dark theme configuration
├── light_theme.dart            # Light theme configuration (NEW)
├── theme_provider.dart         # Theme state management (FUTURE)
└── app_theme.dart              # Barrel file for exports
```

### Key Components

#### 1. Abstract Color Palette
```dart
abstract class ColorPalette extends ThemeExtension<ColorPalette> {
  // Primary tints
  Color get primaryA10;
  Color get primaryA20;
  // ... all colors as abstract getters

  // Required for ThemeExtension
  @override
  ColorPalette copyWith();

  @override
  ColorPalette lerp(ThemeExtension<ColorPalette>? other, double t);
}
```

#### 2. Dark & Light Implementations
```dart
class DarkColorPalette extends ColorPalette { /* dark colors */ }
class LightColorPalette extends ColorPalette { /* light colors */ }
```

#### 3. Usage Pattern
```dart
// Old way (will be deprecated):
Text('Hello', style: TextStyle(color: AppColors.textPrimary))

// New way (theme-aware):
final colors = Theme.of(context).extension<ColorPalette>()!;
Text('Hello', style: TextStyle(color: colors.textPrimary))
```

---

## Implementation Plan

### Phase 1: Create New Theme Infrastructure ✨

#### Step 1.1: Create `color_palette.dart`
**File**: `lib/app/theme/color_palette.dart`

**Content**:
- Abstract `ColorPalette` class extending `ThemeExtension<ColorPalette>`
- All color properties as abstract getters (60+ colors)
- Implement `copyWith()` and `lerp()` methods

#### Step 1.2: Create `DarkColorPalette`
**File**: Update `lib/app/theme/dark_theme.dart`

**Actions**:
- Create `DarkColorPalette` class implementing `ColorPalette`
- Migrate all colors from static `AppColors` to `DarkColorPalette` getters
- Keep `AppColors` class temporarily for backward compatibility
- Add `DarkColorPalette()` to theme extensions

#### Step 1.3: Create Light Theme Boilerplate
**File**: `lib/app/theme/light_theme.dart` (NEW)

**Actions**:
- Create `LightColorPalette` class implementing `ColorPalette`
- Define light mode color mappings (see Color Palette section below)
- Create `lightTheme` ThemeData with light ColorScheme
- Add `LightColorPalette()` to theme extensions

#### Step 1.4: Create Barrel Export
**File**: `lib/app/theme/app_theme.dart` (NEW)

**Content**:
```dart
export 'color_palette.dart';
export 'dark_theme.dart';
export 'light_theme.dart';
```

---

### Phase 2: Update App Configuration 🔧

#### Step 2.1: Update MaterialApp
**File**: `lib/main.dart`

**Changes**:
```dart
// Old:
theme: darkTheme,

// New:
theme: lightTheme,      // Light theme (not applied yet)
darkTheme: darkTheme,   // Dark theme
themeMode: ThemeMode.dark, // Force dark mode for now
```

---

### Phase 3: Migrate Existing Code 🔄

#### Step 3.1: Update Mode Feature Files

**Files to update** (7 files):
1. `lib/features/modes/presentation/mode_setting_screen.dart`
2. `lib/features/modes/presentation/modes_page.dart`
3. `lib/features/modes/presentation/mode_schedule_screen.dart`
4. `lib/features/modes/presentation/mode_session_screen.dart`
5. `lib/features/modes/presentation/app_blocker/app_blocker_picker_screen.dart`
6. `lib/features/modes/presentation/widgets/mode_card.dart`
7. `lib/features/modes/presentation/widgets/mode_start_confirmation_dialog.dart`

**Migration Pattern**:
```dart
// Add at top of build method:
final colors = Theme.of(context).extension<ColorPalette>()!;

// Replace all instances:
AppColors.textPrimary          → colors.textPrimary
AppColors.primaryA10           → colors.primaryA10
AppColors.surfaceA20           → colors.surfaceA20
Theme.of(context).colorScheme.primary → colors.primaryA10
// ... etc
```

#### Step 3.2: Update Other Features (Future)

**Features to migrate** (in order of priority):
1. Alarms feature (`lib/features/alarm/`)
2. Missions feature (`lib/features/missions/`)
3. Settings feature (`lib/features/settings/`)
4. Shared widgets (`lib/shared/widgets/`)

---

### Phase 4: Deprecate Old System 🗑️

#### Step 4.1: Add Deprecation Warnings
**File**: `lib/app/theme/dark_theme.dart`

```dart
@Deprecated('Use Theme.of(context).extension<ColorPalette>()! instead')
class AppColors {
  // ... keep all colors for backward compatibility
}
```

#### Step 4.2: Remove AppColors (Future)
- After all files are migrated
- Remove `AppColors` class entirely
- Remove deprecation warnings

---

## Light Theme Color Palette

### Proposed Light Mode Colors

#### Primary Tints (Darker variants for contrast)
```dart
primaryA10: Color(0xFF00897B)  // Teal 600
primaryA20: Color(0xFF26A69A)  // Teal 400
primaryA30: Color(0xFF4DB6AC)  // Teal 300
primaryA40: Color(0xFF80CBC4)  // Teal 200
primaryA50: Color(0xFFB2DFDB)  // Teal 100
primaryA60: Color(0xFFE0F2F1)  // Teal 50
```

#### Surface Palette (Light backgrounds)
```dart
surfaceA10: Color(0xFFFAFAFA)  // Grey 50 - Scaffold background
surfaceA20: Color(0xFFFFFFFF)  // White - Card
surfaceA30: Color(0xFFF5F5F5)  // Grey 100 - Elevated surface
surfaceA40: Color(0xFFEEEEEE)  // Grey 200
surfaceA50: Color(0xFFBDBDBD)  // Grey 400
surfaceA60: Color(0xFF9E9E9E)  // Grey 500
```

#### Semantic Colors
```dart
success: Color(0xFF2E7D32)     // Green 800
onSuccess: Colors.white

warning: Color(0xFFF57C00)     // Orange 700
onWarning: Colors.white

danger: Color(0xFFC62828)      // Red 800
onDanger: Colors.white

info: Color(0xFF1565C0)        // Blue 800
onInfo: Colors.white
```

#### Mission Colors (Slightly adjusted for light background)
```dart
missionSelfie: Color(0xFF1976D2)  // Blue 700
missionPhoto: Color(0xFF00897B)   // Teal 600
missionShape: Color(0xFF8E24AA)   // Purple 600
missionShake: Color(0xFFF57C00)   // Orange 700
```

#### Text Colors
```dart
textPrimary: Color(0xFF212121)    // Grey 900 - Primary text
textSecondary: Color(0xFF757575)  // Grey 600 - Secondary text
textOnPrimary: Colors.white       // Text on primary color
```

#### Mission Execution Colors
```dart
cameraOverlay: Color(0x99FFFFFF)       // White with 60% opacity
cameraOverlayDim: Color(0x4DFFFFFF)    // White with 30% opacity
validationOverlay: Color(0xB3FFFFFF)   // White with 70% opacity
```

#### Progress/Status Colors (same as dark)
```dart
progressSafe: Color(0xFF4CAF50)      // Green
progressWarning: Color(0xFFFFC107)   // Yellow
progressCritical: Color(0xFFEF5350)  // Red
```

---

## Migration Checklist

### Phase 1: Infrastructure ✅
- [ ] Create `color_palette.dart` with abstract ColorPalette
- [ ] Create `DarkColorPalette` in `dark_theme.dart`
- [ ] Create `LightColorPalette` in `light_theme.dart` (NEW)
- [ ] Create `app_theme.dart` barrel export
- [ ] Add extensions to both theme configurations
- [ ] Mark `AppColors` as deprecated

### Phase 2: App Configuration ✅
- [ ] Update MaterialApp in `main.dart` with both themes
- [ ] Set `themeMode: ThemeMode.dark` to force dark theme

### Phase 3: Mode Feature Migration ✅
- [ ] Update `mode_setting_screen.dart`
  - [ ] Add `final colors = Theme.of(context).extension<ColorPalette>()!;`
  - [ ] Replace `AppColors.textPrimary` → `colors.textPrimary` (lines 179, 233)
  - [ ] Replace any other direct AppColors usage
- [ ] Update `modes_page.dart`
- [ ] Update `mode_schedule_screen.dart`
- [ ] Update `mode_session_screen.dart`
- [ ] Update `app_blocker_picker_screen.dart`
- [ ] Update mode widgets (mode_card.dart, etc.)

### Phase 4: Testing ✅
- [ ] Test all mode screens in dark mode
- [ ] Verify colors match previous implementation
- [ ] Test hot reload after color changes
- [ ] Verify theme transitions work (when light mode enabled in future)

### Phase 5: Documentation ✅
- [ ] Update CLAUDE.md with new theme usage pattern
- [ ] Add inline documentation to ColorPalette
- [ ] Create migration guide for other developers

---

## Code Examples

### Before (Current)
```dart
// Direct static access - NOT theme-aware
Container(
  color: AppColors.surfaceA20,
  child: Text(
    'Hello',
    style: TextStyle(color: AppColors.textPrimary),
  ),
)

// Or mixed approach
Container(
  color: Theme.of(context).colorScheme.surface,
  child: Text(
    'Hello',
    style: TextStyle(color: AppColors.textPrimary), // ❌ Inconsistent
  ),
)
```

### After (New)
```dart
// Theme-aware via extension
final colors = Theme.of(context).extension<ColorPalette>()!;

Container(
  color: colors.surfaceA20,
  child: Text(
    'Hello',
    style: TextStyle(color: colors.textPrimary),
  ),
)

// Still works with ColorScheme for standard properties
Container(
  color: Theme.of(context).colorScheme.surface, // Also valid
  child: Text(
    'Hello',
    style: TextStyle(color: colors.textPrimary),
  ),
)
```

---

## Benefits of New Approach

### For Current Development
1. ✅ **Consistency**: Single way to access colors across entire app
2. ✅ **Type Safety**: Compiler catches typos and missing colors
3. ✅ **Intellisense**: Better autocomplete in IDE
4. ✅ **Maintainability**: Easier to update colors in one place

### For Future Light Mode
1. ✅ **Automatic Switching**: Theme changes automatically update all colors
2. ✅ **No Conditional Logic**: No need for `if (isDark)` checks
3. ✅ **Impossible to Mix**: Can't accidentally use dark colors in light mode
4. ✅ **Easy Testing**: Can test both themes without code changes

---

## Risks & Mitigation

### Risk 1: Breaking Changes
**Risk**: Existing code using `AppColors` directly will break
**Mitigation**: Keep `AppColors` as deprecated class for backward compatibility during migration

### Risk 2: Migration Complexity
**Risk**: Many files need updating (50+ files across features)
**Mitigation**: Migrate feature-by-feature, starting with modes (7 files only)

### Risk 3: Performance
**Risk**: `Theme.of(context).extension<ColorPalette>()!` called frequently
**Mitigation**: Call once per build method, store in local variable `final colors = ...`

### Risk 4: Null Safety
**Risk**: `extension<ColorPalette>()` returns nullable type
**Mitigation**: Use `!` assertion (safe because we always add extension to theme)

---

## Timeline Estimate

| Phase | Tasks | Estimated Time | Priority |
|-------|-------|---------------|----------|
| Phase 1 | Create theme infrastructure | 2-3 hours | HIGH |
| Phase 2 | Update app configuration | 30 minutes | HIGH |
| Phase 3 | Migrate mode feature (7 files) | 2-3 hours | HIGH |
| Phase 4 | Test mode feature | 1 hour | HIGH |
| Phase 5 | Documentation | 1 hour | MEDIUM |
| **Total (Modes Only)** | | **~7-9 hours** | |
| Future: Migrate other features | 40+ files | ~10-15 hours | LOW |
| Future: Remove AppColors | Cleanup | 1 hour | LOW |

---

## Questions for Review

1. ✅ Do you want to use the proposed light theme color palette, or do you have specific brand colors?
2. ✅ Should we migrate all features at once, or start with modes feature only?
3. ✅ Do you want to keep `AppColors` deprecated indefinitely, or remove it after migration?
4. ✅ Should we add theme switching UI now, or wait until later?

---

## Next Steps

1. **Review this plan** and approve color palette choices
2. **Start Phase 1**: Create theme infrastructure files
3. **Complete Phase 2**: Update app configuration
4. **Migrate modes feature** (Phase 3-4)
5. **Plan future migrations** for other features

---

## Notes

- This approach is recommended by Flutter team for complex color systems
- ThemeExtension is available since Flutter 3.0
- Many production apps use this pattern (e.g., Google's Material 3 examples)
- Light mode colors chosen to maintain ~4.5:1 contrast ratio for WCAG AA compliance
- Color choices based on Material Design 2 color system for consistency

---

**Status**: 📋 Awaiting approval
**Created**: 2025-12-30
**Author**: Claude Code
**Version**: 1.0
