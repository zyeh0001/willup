# UI Style Rules (Non-Negotiables)

This document defines the mandatory style rules for the WillUp design system. All contributors must follow these rules when creating or modifying UI components.

---

## Core Principle

**No widget or page can introduce new colors/spacing/radius outside tokens.**
If a new value is needed, it must become a token first.

---

## Color Rules

### DO

- Use `Theme.of(context).colorScheme.*` or `SupabaseColors.*` tokens
- Use semantic color tokens (`foreground`, `foregroundLight`, `foregroundMuted`)
- Use layered surfaces (`bg`, `surface75`, `surface100`, `surface200`, `surface300`)
- Use accent colors only for primary actions and interactive elements

### DON'T

- Use `Color(0x...)` or `Colors.*` directly in widgets
- Use hardcoded hex values outside token files
- Use brand/accent colors for non-interactive elements
- Create new color variants without adding them to tokens first

**Allowed exceptions:** Only in `lib/app/theme/supabase_colors.dart`

---

## Spacing Rules

### DO

- Use spacing tokens: `SupabaseTokens.s1` (4), `s2` (8), `s3` (12), `s4` (16), `s5` (24), `s6` (32), `s7` (48)
- Use consistent padding patterns:
  - Screen padding: 16px (mobile)
  - Card padding: 16px
  - List item padding: 12-16px
  - Section spacing: 24-32px

### DON'T

- Use raw numbers like `EdgeInsets.all(14)` or `SizedBox(height: 23)`
- Mix different spacing scales
- Create custom padding values without adding them as tokens

---

## Border Radius Rules

### DO

- Use radius tokens: `SupabaseTokens.rSm` (6), `rMd` (8), `rLg` (12), `rXl` (16), `rFull` (999)
- Use consistent radius by component:
  - Buttons: 8px
  - Cards: 12px
  - Inputs: 8px
  - Badges/Pills: 999px (full)

### DON'T

- Use arbitrary radius values like `BorderRadius.circular(10)`
- Mix different radius scales on the same screen

---

## Elevation & Shadow Rules

### DO

- Use surfaces/borders to create depth, NOT shadows
- Default elevation to 0 for all components
- Use border colors to define boundaries (`borderDefault`, `borderStrong`, `borderMuted`)

### DON'T

- Use `elevation` parameter unless explicitly approved
- Use `BoxShadow` for visual hierarchy
- Use multiple shadow styles

**Allowed exceptions:** System overlays (dialogs, dropdowns) may use subtle overlay backgrounds

---

## Typography Rules

### DO

- Use `Theme.of(context).textTheme.*` for all text
- Use `FontWeight.w500` for titles and labels (not bold)
- Use semantic text styles:
  - Titles: `titleLarge`, `titleMedium`, `titleSmall`
  - Body: `bodyLarge`, `bodyMedium`, `bodySmall`
  - Labels: `labelLarge`, `labelMedium`, `labelSmall`

### DON'T

- Use hardcoded font sizes like `fontSize: 15`
- Use `FontWeight.w700` for body text
- Create custom text styles outside the theme

---

## Border Rules

### DO

- Use 1px borders with `borderDefault` color for standard borders
- Use `borderStrong` for emphasized/hover states
- Use `borderMuted` for subtle dividers

### DON'T

- Use borders thicker than 2px
- Use colored borders except for focus states or status indicators

---

## Component Rules

### Buttons

- Primary: Filled with `brandTeal400`, white text
- Secondary: Outlined with `borderStrong`, `foreground` text
- Ghost: Text only with `foregroundLight`
- Always use 8px radius, 0 elevation

### Cards

- Background: `surface75`
- Border: 1px `borderDefault`
- Radius: 12px
- Padding: 16px
- No shadows

### Inputs

- Background: `surface75`
- Border: 1px `borderDefault`
- Radius: 8px
- Focus: `brandTeal400` with 0.5 opacity border
- Padding: 16px horizontal, 14px vertical

### Dialogs/Modals

- Background: `surface75`
- Border: 1px `borderDefault`
- Radius: 12px
- Elevation: 0

---

## Interaction Rules

### DO

- Use 150ms duration for hover/tap transitions
- Use surface color changes for hover states (e.g., `surface75` -> `surface200`)
- Use `AnimatedContainer` for smooth transitions

### DON'T

- Use abrupt state changes without animation
- Use complex animation durations > 300ms for micro-interactions

---

## Review Checklist

Before submitting UI changes, verify:

- [ ] No `Color(0x...)` outside token files
- [ ] No raw padding/margin numbers outside tokens
- [ ] No raw radius values outside tokens
- [ ] Elevation is 0 (or has explicit approval)
- [ ] Using theme colors via `Theme.of(context)` or token constants
- [ ] Using theme text styles via `textTheme`
- [ ] Borders use token colors
- [ ] Interactions have smooth transitions

---

## Enforcement

1. **Code Review**: All PRs must pass the UI style checklist
2. **Static Analysis**: Consider adding custom lint rules for `Color(0x` patterns
3. **Design Playground**: Test all widget variants in the design playground before migrating pages
