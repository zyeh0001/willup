# Design Playground Checklist

This document outlines what must be validated in the Design Playground before migrating pages.

## Accessing the Playground

The playground is available at `/design-playground` route in debug builds only.

From the app, you can navigate to it by adding a temporary debug button or using Flutter DevTools.

---

## Sections to Validate

### Typography
- [ ] `headlineLarge` - 32px, w500, foreground
- [ ] `headlineMedium` - 24px, w500, foreground
- [ ] `headlineSmall` - 20px, w500, foreground
- [ ] `titleLarge` - 18px, w500, foreground
- [ ] `titleMedium` - 16px, w500, foreground
- [ ] `titleSmall` - 14px, w500, foreground
- [ ] `bodyLarge` - 16px, w400, foreground
- [ ] `bodyMedium` - 14px, w400, foregroundLight
- [ ] `bodySmall` - 12px, w400, foregroundLighter
- [ ] `labelLarge` - 14px, w500, foreground
- [ ] `labelMedium` - 12px, w500, foregroundLight
- [ ] `labelSmall` - 11px, w500, foregroundLighter

### Surfaces & Colors
- [ ] Background layers: bg → surface75 → surface100 → surface200 → surface300
- [ ] Text colors: foreground → foregroundLight → foregroundLighter → foregroundMuted
- [ ] Border colors: borderMuted, borderDefault, borderStrong
- [ ] Brand colors: brand, brandTeal500, brandTeal600
- [ ] Semantic colors: success, warning, destructive, info

### Buttons
- [ ] Primary (Elevated) - Default, With Icon, Disabled, Loading
- [ ] Secondary (Outlined) - Default, With Icon, Disabled
- [ ] Tertiary (Text) - Default, With Icon, Disabled
- [ ] Destructive variant

### Inputs
- [ ] Default input with placeholder
- [ ] Input with label
- [ ] Input with prefix/suffix icons
- [ ] Error state with error text
- [ ] Helper text below input

### Cards & Panels
- [ ] Default card with title and content
- [ ] Card with action buttons
- [ ] Nested surfaces (layering demonstration)

### Dialogs & Modals
- [ ] Alert dialog (single button)
- [ ] Confirm dialog (two buttons, destructive)
- [ ] Bottom sheet with drag handle

### List Items
- [ ] Default list tile with icon, title, subtitle, trailing
- [ ] List tile with switch
- [ ] Selected list tile state

### Chips & Badges
- [ ] Status badges: Neutral, Success, Warning, Error, Info, Brand
- [ ] Chips: Default, With Avatar, Deletable, Filter, Action

### Controls
- [ ] Switch: On, Off, Disabled On, Disabled Off
- [ ] Checkbox: Checked, Unchecked, Disabled
- [ ] Radio buttons (using RadioGroup)
- [ ] Slider

### Progress Indicators
- [ ] Linear progress (determinate)
- [ ] Linear progress (indeterminate)
- [ ] Circular progress (determinate)
- [ ] Circular progress (indeterminate)
- [ ] Small circular progress

---

## Acceptance Criteria

Before migrating pages, verify:

1. **Visual Consistency**
   - [ ] All components look cohesive
   - [ ] Colors follow the token system
   - [ ] Spacing is consistent (4-based scale)
   - [ ] Borders are subtle, no shadows

2. **Dark Mode**
   - [ ] All surfaces have proper contrast
   - [ ] Text is readable on all backgrounds
   - [ ] Focus states are visible

3. **Interactions**
   - [ ] Hover/tap states are smooth
   - [ ] Disabled states are clearly muted
   - [ ] Loading states are clear

4. **Accessibility**
   - [ ] Color contrast meets WCAG guidelines
   - [ ] Touch targets are adequate (48px minimum)
   - [ ] Focus indicators are visible

---

## How to Use

1. Navigate to `/design-playground` in debug mode
2. Review each section visually
3. Check off items as you verify them
4. Note any issues in the migration report
5. Fix issues before proceeding to page migration
