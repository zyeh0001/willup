---
name: re-design
description: Transform existing Flutter UI to match Supabase's modern dark theme design style while preserving all existing functionality
---

# Supabase-Style Flutter Design Transformation

## Overview

Transform existing Flutter UI components to match Supabase's modern dark theme aesthetic - clean, minimal, and professional. This skill focuses on visual design changes ONLY - all existing functionality, state management, and business logic must be preserved.

**IMPORTANT**: All styling MUST use colors from the existing theme at `lib/app/theme/dark_theme.dart`. If new colors are needed, add them to `AppColors` class in that file.

## Design Philosophy

Supabase uses a sophisticated dark theme with these core principles:

1. **Layered Surfaces** - Multiple surface levels create depth without harsh contrasts
2. **Subtle Interactions** - Hover states and transitions feel refined, not jarring
3. **Soft Boundaries** - Borders are used sparingly with low opacity
4. **Generous Spacing** - Breathing room between elements improves readability
5. **Muted Colors** - Primary colors are desaturated; accents are purposeful

## Using the Existing Theme

### Available Colors (from dark_theme.dart)

| Purpose | Use This Color |
|---------|----------------|
| Scaffold background | `AppColors.surfaceA10` |
| Card background | `AppColors.surfaceA20` |
| Elevated surfaces | `AppColors.surfaceA30` |
| Hover/selected states | `AppColors.surfaceA40` |
| Borders (subtle) | `AppColors.surfaceA40` |
| Primary accent | `AppColors.primaryA10` (teal) |
| Primary hover | `AppColors.primaryA20` |
| Primary text | `AppColors.textPrimary` (white) |
| Secondary text | `AppColors.textSecondary` |
| Muted/disabled text | `AppColors.surfaceA60` |

### Adding New Colors (if needed)

If Supabase-style colors are needed that don't exist, add them to `AppColors` in `dark_theme.dart`:

```dart
// ===== Supabase-Inspired Additions (add if needed) =====
static const borderSubtle = Color(0xFF262626);    // Subtle borders
static const borderStrong = Color(0xFF3D3D3D);    // Emphasized borders
static const textMuted = Color(0xFF525252);       // Disabled/placeholder text
```

## Design Guidelines

### Typography

```dart
// Supabase favors medium weight (500) for most text
FontWeight.w400  // Body text
FontWeight.w500  // Titles, labels, buttons (most common)
FontWeight.w600  // Emphasis, badges
FontWeight.w700  // Headlines only (use sparingly)

// Text sizes (compact, readable)
12.0  // Labels, badges, captions
14.0  // Body text (most common)
16.0  // Subtitles, button text
18.0  // Section titles
20.0  // Page titles
24.0  // Large headings
```

### Spacing

```dart
// Use consistent spacing throughout
const double spacing1 = 4.0;   // Tight
const double spacing2 = 8.0;   // Default gap
const double spacing3 = 12.0;  // Comfortable
const double spacing4 = 16.0;  // Card padding
const double spacing6 = 24.0;  // Section gaps
```

### Border Radius

```dart
// Supabase radius system
const double radiusSm = 6.0;    // Small buttons, badges
const double radiusMd = 8.0;    // Default cards, inputs
const double radiusLg = 12.0;   // Modals, larger cards
const double radiusFull = 999.0; // Pills, avatars
```

### Shadows

Supabase uses minimal shadows - rely on borders and surface color hierarchy instead:

```dart
// Use sparingly
elevation: 0,  // Cards (use border instead)
elevation: 1,  // Dropdowns
elevation: 2,  // Modals only
```

## Component Patterns

### Cards (Supabase Style)

```dart
Container(
  decoration: BoxDecoration(
    color: Theme.of(context).colorScheme.surface,  // AppColors.surfaceA20
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: AppColors.surfaceA40,
      width: 1,
    ),
  ),
  child: Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      hoverColor: AppColors.surfaceA30,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  ),
)
```

### Buttons

```dart
// Primary button - use theme's elevated button
ElevatedButton(
  style: ElevatedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    ),
  ),
  onPressed: onPressed,
  child: Text(label),
)

// Secondary/Ghost button
TextButton(
  style: TextButton.styleFrom(
    foregroundColor: AppColors.textSecondary,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  ),
  onPressed: onPressed,
  child: Text(label),
)
```

### Input Fields

Use the existing `inputDecorationTheme` from `dark_theme.dart` - it's already properly configured.

### List Items

```dart
ListTile(
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(8),
  ),
  leading: Icon(icon, color: AppColors.textSecondary, size: 20),
  title: Text(
    title,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
  ),
  subtitle: Text(
    subtitle,
    style: TextStyle(
      fontSize: 12,
      color: AppColors.textSecondary,
    ),
  ),
)
```

### Badges/Pills

```dart
Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  decoration: BoxDecoration(
    color: statusColor.withOpacity(0.12),
    borderRadius: BorderRadius.circular(999),
    border: Border.all(
      color: statusColor.withOpacity(0.3),
      width: 1,
    ),
  ),
  child: Text(
    label,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: statusColor,
    ),
  ),
)
```

## Transformation Checklist

When transforming a component:

### 1. Colors
- [ ] Use `Theme.of(context)` or `AppColors` - no hardcoded hex values
- [ ] Ensure proper color hierarchy (primary text > secondary > muted)
- [ ] Add subtle borders instead of relying on elevation/shadows

### 2. Typography
- [ ] Use `FontWeight.w500` for titles/labels (not bold)
- [ ] Use 14px for body, 12px for captions
- [ ] Use existing `textTheme` from theme when possible

### 3. Spacing
- [ ] Consistent padding (16px cards, 12px list items)
- [ ] Proper gaps between elements (8-16px)
- [ ] Generous section spacing

### 4. Borders & Radius
- [ ] 8-12px radius for cards
- [ ] 6px for small elements
- [ ] 999px for pills/badges
- [ ] 1px borders with `surfaceA40` color

### 5. Interactions
- [ ] Smooth hover/tap states with surface color change
- [ ] Use `AnimatedContainer` with 150ms duration for transitions

## Preservation Rules

### MUST Preserve

1. All `onTap`, `onPressed`, callback handlers
2. All state management (Riverpod providers, setState)
3. All navigation logic (go_router routes)
4. All conditional rendering logic
5. All model bindings and data flow
6. All form validation and error handling
7. All accessibility features

### ONLY Change

1. Visual styling (colors, spacing, radius, shadows)
2. Font weights and sizes
3. Padding and margins
4. Widget hierarchy ONLY when needed for proper styling

## Testing After Transformation

After applying design changes:

1. [ ] Verify all tap handlers work
2. [ ] Verify navigation flows correctly
3. [ ] Verify state updates reflect in UI
4. [ ] Run `flutter analyze` - no new warnings
5. [ ] Run existing tests - no regressions
