# UI Inventory

This document inventories all screens, widgets, and theme files for the WillUp design refactor.

---

## Summary

| Category | Count |
|----------|-------|
| Feature Screens/Pages | 15 |
| Feature-Specific Widgets | 24 |
| Shared Widgets | 15 |
| Theme Files | 1 |
| Total Dart Files | ~150 |

---

## Core Screens by Feature Area

### Alarm Feature

**Location:** `lib/features/alarm/presentation/`

| Screen | File | Description |
|--------|------|-------------|
| Alarms List (Home) | `alarms_page.dart` | Main alarms list with alarm cards |
| Create/Edit Alarm | `create_edit_alarm_screen.dart` | Alarm configuration form |
| Alarm Ringing | `alarm_ringing_screen.dart` | Full-screen alarm UI with wake lock |

**Feature Widgets:**
- `widgets/alarm_card.dart` - Alarm preview card with days, toggle
- `widgets/snooze_config_modal.dart` - Snooze configuration modal

---

### Missions Feature

**Location:** `lib/features/missions/presentation/`

| Screen | File | Description |
|--------|------|-------------|
| Mission Selection | `missions_page.dart` | List of available missions |
| Mission Success | `mission_success_screen.dart` | Mission completion screen |
| Selfie Execution | `selfie_execution_screen.dart` | Mirror photo mission |
| Shake Execution | `shake_execution_screen.dart` | Shake phone mission |
| Shape Execution | `shape_execution_screen.dart` | Draw shape mission |

**Feature Widgets:**
- `widgets/mission_card.dart` - Mission selection card
- `widgets/mission_detail_modal.dart` - Mission details bottom sheet
- `widgets/mission_configuration_sheet.dart` - Mission config sheet
- `widgets/mission_configuration_widgets.dart` - Config widgets (selfie, shake, shape)
- `widgets/shape_drawing_canvas.dart` - Custom canvas for shape drawing
- `widgets/shape_mission_config.dart` - Shape-specific config

---

### Modes Feature

**Location:** `lib/features/modes/presentation/`

| Screen | File | Description |
|--------|------|-------------|
| Modes List | `modes_page.dart` | Sleep, Focus, custom modes list |
| Mode Settings | `mode_setting_screen.dart` | Create/Edit mode config |
| Mode Session | `mode_session_screen.dart` | Active mode screen |
| Mode Start Confirmation | `mode_start_confirmation_screen.dart` | Start confirmation overlay |
| Mode Schedule | `mode_schedule_screen.dart` | Schedule configuration |
| White Noise Selection | `mode_white_noise_screen.dart` | White noise picker |

**App Blocker Sub-feature:**
- `app_blocker/app_blocker_picker_screen.dart` - App selection for blocking
- `app_blocker/app_blocker_setup_wizard.dart` - Permission wizard
- `app_blocker/permission_steps.dart` - Permission step UI
- `app_blocker/app_blocker_controller.dart` - Blocker logic

**Feature Widgets:**
- `widgets/mode_start_confirmation_dialog.dart` - Confirmation modal
- `widgets/animated_timer_display.dart` - Countdown timer
- `widgets/session_control_bar.dart` - Play/Pause/Stop controls
- `widgets/session_settings_overlay.dart` - Session settings panel
- `widgets/white_noise_control_card.dart` - White noise Play/Pause card

---

### Settings Feature

**Location:** `lib/features/settings/`

| Screen | File | Description |
|--------|------|-------------|
| Settings | `settings_screen.dart` | App preferences |

---

## Shared Widgets (Reusable Components)

**Location:** `lib/shared/widgets/`

### Buttons
| Widget | File | Usage |
|--------|------|-------|
| PrimaryButton | `primary_button.dart` | All forms, modals, confirmations |
| FixedSaveButton | `fixed_save_button.dart` | Sticky save button for forms |
| OverflowMenuButton | `overflow_menu_button.dart` | Card menus (edit/delete) |

### Cards & Containers
| Widget | File | Usage |
|--------|------|-------|
| OptionCard | `option_card.dart` | All configuration screens |
| SettingsCard | `settings_card.dart` | Settings-specific card |

### Input/Picker Widgets
| Widget | File | Usage |
|--------|------|-------|
| TimePickerWidget | `time_picker.dart` | Alarm/Mode time selection |
| HourPicker | `hour_picker.dart` | Hour selection |
| MinutePicker | `minute_picker.dart` | Minute selection |
| DaySelector | `day_selector.dart` | Days of week (M•T•W pattern) |
| NameField | `name_field.dart` | Text input for names |
| SoundPickerModal | `sound_picker_modal.dart` | Sound/audio selection |

### Dialogs & Modals
| Widget | File | Usage |
|--------|------|-------|
| ConfirmationDialog | `confirmation_dialog.dart` | Destructive action confirmations |
| DiscardChangesDialog | `discard_changes_dialog.dart` | Unsaved changes warning |

### Permissions & Banners
| Widget | File | Usage |
|--------|------|-------|
| FullScreenPermissionBanner | `full_screen_permission_banner.dart` | Permission requests |
| PermissionWizard | `permissions/widgets/permission_wizard.dart` | Multi-step permissions |

### Utility
| Widget | File | Usage |
|--------|------|-------|
| EmptyStateWidget | `empty_state_widget.dart` | Empty state placeholders |

---

## Hotspot Widgets (Highest Priority for Refactor)

These widgets are used most frequently across the app:

| Priority | Widget | Used In |
|----------|--------|---------|
| 1 | **OptionCard** | Alarm config, Mode config, Mission config, Settings |
| 2 | **PrimaryButton** | All forms, modals, confirmations |
| 3 | **OverflowMenuButton** | Alarm cards, Mode cards |
| 4 | **SoundPickerModal** | Modes (white noise), Alarm (sound) |
| 5 | **ConfirmationDialog** | Delete actions across all features |
| 6 | **TimePickerWidget** | Alarm creation, Mode scheduling |
| 7 | **DaySelector** | Alarm creation, Mode scheduling |
| 8 | **AlarmCard** | Alarms list page |
| 9 | **MissionCard** | Mission selection |
| 10 | **WhiteNoiseControlCard** | Mode session screen |

---

## Current Theme Files

**Location:** `lib/app/theme/`

| File | Contents |
|------|----------|
| `dark_theme.dart` | Complete dark theme with AppColors class and darkTheme ThemeData |

### Existing Color System (AppColors)
- Primary tints: `primaryA10` - `primaryA60` (teal gradient)
- Surface palette: `surfaceA10` - `surfaceA60` (gray gradient)
- Semantic: `success`, `warning`, `danger`, `info`
- Mission colors: `selfieBlue`, `photoTeal`, `shapePurple`, `shakeOrange`
- Text: `textPrimary`, `textSecondary`

### Existing Theme Components
- AppBar styling
- Button themes (elevated, outlined, text)
- Card theme
- Input decoration theme
- Navigation bar theme
- Divider theme
- FAB theme
- Checkbox/Switch themes
- ListTile theme
- SnackBar theme

---

## Migration Priority

### Phase 1: Tokens & Theme
1. Create `supabase_tokens.dart` (spacing, radius, borders)
2. Create `supabase_colors.dart` (layered surfaces, semantic colors)
3. Create `supabase_theme.dart` (ThemeData from tokens)

### Phase 2: Core Shared Widgets
1. OptionCard (highest impact)
2. PrimaryButton
3. ConfirmationDialog
4. Inputs (NameField, TimePickerWidget)

### Phase 3: Feature Widgets
1. AlarmCard
2. MissionCard
3. Mode widgets (confirmation dialog, control bar)

### Phase 4: Screens
1. Alarm screens (alarms list, create/edit, ringing)
2. Modes screens (list, session, settings)
3. Mission screens (selection, execution)
4. Settings screen

---

## Files to Create

| Phase | File | Purpose |
|-------|------|---------|
| 1 | `lib/app/theme/supabase_tokens.dart` | Spacing, radius, border tokens |
| 1 | `lib/app/theme/supabase_colors.dart` | Color palette tokens |
| 2 | `lib/app/theme/supabase_theme.dart` | ThemeData from tokens |
| 3 | `lib/dev/design_playground_page.dart` | Widget showcase/QA |

---

## Success Criteria

- [ ] Dark theme working correctly
- [ ] Visual consistency across all core widgets
- [ ] Minimal use of shadows/elevation
- [ ] Surfaces/layers are obvious and repeatable
- [ ] Pages require minimal per-page styling
- [ ] No hardcoded colors outside token files
- [ ] No raw spacing/radius values outside token files
