---
name: refactor-design
description: Transform Flutter UI to match Supabase's modern dark theme - token-driven, layered surfaces, minimal shadows
---

# Refactor Design: Supabase-Style Flutter Transformation

## Overview

Transform existing Flutter UI components to match Supabase's modern dark theme aesthetic. This skill applies a comprehensive token-driven design system with layered surfaces, restrained accent usage, and consistent spacing/radius/typography.

**Goal**: Apply Supabase's design principles to Flutter components while preserving all existing functionality, state management, and business logic.

## Design Philosophy

Supabase's documented approach emphasizes:

1. **Token-Driven Theming** - All styles flow from a central token set
2. **Layered Surfaces** - Depth through background layers, not shadows
3. **Restrained Accents** - Brand colors only for primary actions/links
4. **Consistent Spacing** - 4-based spacing system throughout
5. **Subtle Interactions** - Refined hover states and transitions

## Non-Goals

- Rebuilding app navigation or information architecture
- Pixel-perfect replication of supabase.com marketing pages
- Changing business logic or state management
- Adding new functionality

---

## Token Model

### Background Layering (Core Concept)

Map these conceptual layers to Flutter surfaces:

| Token | Purpose | Hex Value |
|-------|---------|-----------|
| `bg` | App background | `#0D0D0D` |
| `surface75` | Primary surface (cards) | `#171717` |
| `surface100` | Elevated surface | `#1C1C1C` |
| `surface200` | Menus/dropdowns | `#262626` |
| `surface300` | Higher stacked surfaces | `#303030` |
| `overlay` | Popovers/overlays | `#000000` 80% |
| `control` | Inputs/toggles | `surface75` |

### Text Colors

| Token | Purpose | Hex Value |
|-------|---------|-----------|
| `foreground` | Primary text | `#EDEDED` |
| `foregroundLight` | Secondary text | `#A1A1A1` |
| `foregroundLighter` | Tertiary/muted | `#6B6B6B` |
| `foregroundMuted` | Disabled/placeholder | `#525252` |

### Border Colors

| Token | Purpose | Hex Value |
|-------|---------|-----------|
| `borderDefault` | Standard borders | `#262626` |
| `borderStrong` | Emphasized borders | `#3D3D3D` |
| `borderMuted` | Subtle borders | `#1F1F1F` |

### Brand/Accent Colors

| Token | Purpose | Hex Value |
|-------|---------|-----------|
| `brandTeal400` | Primary accent | `#77DAC8` |
| `brandTeal500` | Accent hover | `#5FCFB8` |
| `brandTeal600` | Accent active | `#4AC4AB` |
| `destructive` | Error/danger | `#EF4444` |
| `warning` | Warning states | `#F4BB44` |
| `success` | Success states | `#3ECF8E` |

---

## Spacing System

4-based spacing scale:

```dart
xs:  4.0   // gap-1 - Tight
sm:  8.0   // gap-2 - Default gap
md:  12.0  // gap-3 - Comfortable
lg:  16.0  // gap-4 - Card padding
xl:  20.0  // gap-5
xxl: 24.0  // gap-6 - Section gaps
xxxl: 32.0 // gap-8 - Large sections
```

### Usage Rules

| Context | Spacing |
|---------|---------|
| Screen padding (mobile) | 16 |
| Screen padding (desktop) | 24 |
| Card padding | 16 |
| Row padding | 12-16 |
| Section spacing | 24-32 |
| Dense lists | 12 vertical |

---

## Typography System

### Font Scale

```dart
fontSm:   12.0  // Labels, badges, captions
fontBase: 14.0  // Body text (most common)
fontLg:   16.0  // Subtitles, button text
fontXl:   20.0  // Section titles
font2xl:  24.0  // Page titles
font3xl:  32.0  // Large headings
```

### Font Weights

```dart
w400  // Body text
w500  // Titles, labels, buttons (most common)
w600  // Emphasis, badges
w700  // Headlines only (use sparingly)
```

### Semantic Text Styles

| Style | Size | Weight | Color |
|-------|------|--------|-------|
| `titleLarge` | 18 | w500 | foreground |
| `titleMedium` | 16 | w500 | foreground |
| `titleSmall` | 14 | w500 | foreground |
| `bodyLarge` | 16 | w400 | foreground |
| `bodyMedium` | 14 | w400 | foregroundLight |
| `bodySmall` | 12 | w400 | foregroundLighter |
| `labelLarge` | 14 | w500 | foreground |
| `labelMedium` | 12 | w500 | foregroundLight |
| `labelSmall` | 11 | w500 | foregroundLighter |

---

## Border Radius System

```dart
sm:   6.0   // Small buttons, badges
md:   8.0   // Default cards, inputs
lg:   12.0  // Modals, larger cards
xl:   16.0  // Extra large containers
full: 999.0 // Pills, avatars
```

### Border Width

Default: `1.0px` for all borders

---

## Component Recipes

### Cards (Highest Priority)

```dart
Container(
  decoration: BoxDecoration(
    color: SupabaseColors.surface75,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: SupabaseColors.borderDefault,
      width: 1,
    ),
  ),
  child: Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      hoverColor: SupabaseColors.surface200,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  ),
)
```

### Buttons

**Primary Button**:
```dart
ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: SupabaseColors.brandTeal400,
    foregroundColor: SupabaseColors.background,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    ),
  ),
  onPressed: onPressed,
  child: Text(label, style: TextStyle(fontWeight: FontWeight.w500)),
)
```

**Secondary/Outlined Button**:
```dart
OutlinedButton(
  style: OutlinedButton.styleFrom(
    foregroundColor: SupabaseColors.foreground,
    side: BorderSide(color: SupabaseColors.borderStrong, width: 1),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    ),
  ),
  onPressed: onPressed,
  child: Text(label),
)
```

**Ghost/Text Button**:
```dart
TextButton(
  style: TextButton.styleFrom(
    foregroundColor: SupabaseColors.foregroundLight,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  ),
  onPressed: onPressed,
  child: Text(label),
)
```

### Input Fields

```dart
InputDecoration(
  filled: true,
  fillColor: SupabaseColors.surface75,
  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  hintStyle: TextStyle(color: SupabaseColors.foregroundMuted),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: SupabaseColors.borderDefault),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(
      color: SupabaseColors.brandTeal400.withOpacity(0.5),
      width: 1.5,
    ),
  ),
)
```

### Dialogs/Modals

```dart
DialogTheme(
  backgroundColor: SupabaseColors.surface75,
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: BorderSide(color: SupabaseColors.borderDefault),
  ),
)
```

### List Items

```dart
ListTile(
  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(8),
  ),
  leading: Icon(icon, color: SupabaseColors.foregroundLight, size: 20),
  title: Text(
    title,
    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
  ),
  subtitle: Text(
    subtitle,
    style: TextStyle(fontSize: 12, color: SupabaseColors.foregroundLight),
  ),
)
```

### Badges/Pills

```dart
Container(
  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

---

## Migration Procedure

### Phase 1: Inventory & Setup

1. **Identify target files** - List screens and shared widgets to transform
2. **Check for style hotspots** - Find hardcoded colors, paddings, radii
3. **Verify theme file exists** - Ensure `lib/app/theme/dark_theme.dart` is accessible

### Phase 2: Apply Token System

1. Replace direct `Colors.*` usage with theme colors
2. Replace raw padding values with spacing constants
3. Replace hardcoded radii with radius tokens
4. Remove unnecessary elevation/shadows

### Phase 3: Transform Components

Priority order:
1. Cards/Panels - Most visual impact
2. Buttons - Primary interaction elements
3. Inputs - Form consistency
4. Dialogs/Modals - Overlays and popovers
5. List items - Data display consistency

### Phase 4: Quality Assurance

- [ ] Light/dark theme parity (if applicable)
- [ ] Contrast accessibility check
- [ ] Tap target size verification
- [ ] Spacing consistency audit
- [ ] Run `flutter analyze`
- [ ] Run existing tests

---

## Do / Don't Rules

### DO

- Use surfaces to create depth, not shadows
- Use muted text for secondary info
- Use borders to define structure
- Keep layouts airy but not wasteful
- Use `Theme.of(context)` for colors
- Use consistent spacing multiples of 4
- Apply 150ms transitions for interactions

### DON'T

- Use brand/accent colors everywhere (only for primary actions)
- Add random radii and paddings
- Mix multiple shadow styles
- Hardcode colors in widgets
- Add elevation where borders suffice
- Use `FontWeight.w700` for body text

---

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

---

## Transformation Checklist

For each component transformed:

### Colors
- [ ] Using `Theme.of(context)` or token constants - no hardcoded hex
- [ ] Proper color hierarchy (foreground > foregroundLight > foregroundMuted)
- [ ] Subtle borders instead of elevation/shadows

### Typography
- [ ] Using `FontWeight.w500` for titles/labels (not bold)
- [ ] 14px for body, 12px for captions
- [ ] Using existing `textTheme` when possible

### Spacing
- [ ] Consistent padding (16px cards, 12px list items)
- [ ] Proper gaps between elements (8-16px)
- [ ] Generous section spacing (24-32px)

### Borders & Radius
- [ ] 8-12px radius for cards
- [ ] 6px for small elements
- [ ] 999px for pills/badges
- [ ] 1px borders with `borderDefault` color

### Interactions
- [ ] Smooth hover/tap states with surface color change
- [ ] Using `AnimatedContainer` with 150ms duration for transitions

---

## Testing After Transformation

1. [ ] Verify all tap handlers work
2. [ ] Verify navigation flows correctly
3. [ ] Verify state updates reflect in UI
4. [ ] Run `flutter analyze` - no new warnings
5. [ ] Run existing tests - no regressions
