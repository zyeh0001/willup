# Tasks: Alarm Flow Refactoring

**Input**: Design documents from `/specs/001-refactor-the-current/`
**Prerequisites**: plan.md, research.md, data-model.md, contracts/

## Format: `[ID] [P?] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- Include exact file paths in descriptions

## Path Conventions
- Shared widgets: `lib/shared/widgets/`
- Alarm feature widgets: `lib/features/alarm/presentation/widgets/`
- Main alarm screen: `lib/features/alarm/presentation/alarm_screen.dart`

## Phase 3.1: Setup
- [x] T001 Create directory structure for shared widgets at lib/shared/widgets/
- [x] T002 Create directory structure for alarm section widgets at lib/features/alarm/presentation/widgets/

## Phase 3.2: Extract Shared Widgets (MVP - No Tests)
**IMPORTANT: Extract widgets preserving all existing functionality**
- [x] T003 [P] Extract TimePicker widget to lib/shared/widgets/time_picker.dart (hour/minute wheel scroll with AM/PM toggle, uses Theme.of(context) colors)
- [x] T004 [P] Extract DaySelector widget to lib/shared/widgets/day_selector.dart (daily checkbox + 7-day grid, uses Theme.of(context) colors)
- [x] T005 [P] Extract OptionCard widget to lib/shared/widgets/option_card.dart (toggle card with icon/title/subtitle/switch, uses Theme.of(context) colors)

## Phase 3.3: Create Alarm Section Widgets
**IMPORTANT: Create section widgets using extracted shared widgets**
- [x] T006 [P] Create TimeSection widget in lib/features/alarm/presentation/widgets/time_section.dart (uses TimePicker, manages local time state)
- [x] T007 [P] Create DaySection widget in lib/features/alarm/presentation/widgets/day_section.dart (uses DaySelector, manages day selection state)
- [x] T008 [P] Create NameSection widget in lib/features/alarm/presentation/widgets/name_section.dart (alarm name text input with clear icon)
- [x] T009 [P] Create MissionSection widget in lib/features/alarm/presentation/widgets/mission_section.dart (mission list display, add/remove missions)
- [x] T010 [P] Create OptionsSection widget in lib/features/alarm/presentation/widgets/options_section.dart (uses OptionCard for sound/vibration/snooze)
- [x] T011 [P] Create SaveSection widget in lib/features/alarm/presentation/widgets/save_section.dart (save button with alarm scheduling logic)

## Phase 3.4: Refactor Main AlarmScreen
**IMPORTANT: Replace inline widgets with section widgets, preserve all functionality**
- [x] T012 Import all shared widgets (TimePicker, DaySelector, OptionCard) in alarm section widgets
- [x] T013 Import all alarm section widgets in lib/features/alarm/presentation/alarm_screen.dart
- [x] T014 Replace time picker code in AlarmScreen with TimeSection widget
- [x] T015 Replace day selector code in AlarmScreen with DaySection widget
- [x] T016 Replace alarm name input code in AlarmScreen with NameSection widget
- [x] T017 Replace mission list code in AlarmScreen with MissionSection widget
- [x] T018 Replace options code in AlarmScreen with OptionsSection widget
- [x] T019 Replace save button code in AlarmScreen with SaveSection widget

## Phase 3.5: Cleanup & Validation
- [x] T020 Remove old inline widget code from AlarmScreen (after verifying all sections work)
- [x] T021 Verify alarm scheduling still works (manual test: set alarm, check notification)
- [x] T022 Verify all UI interactions work (time selection, day selection, name input, missions, options, save)
- [x] T023 Run flutter analyze and fix any linting issues
- [x] T024 Run dart format . to format all refactored code

## Dependencies
- T001, T002 must complete before all other tasks
- T003-T005 (shared widgets) before T006-T011 (section widgets)
- T006-T011 (section widgets) before T012-T019 (AlarmScreen refactor)
- T012-T019 must complete sequentially (same file - alarm_screen.dart)
- T020-T024 run after T019 completes

## Parallel Execution Examples
```bash
# After T002 completes, extract all shared widgets in parallel:
# T003: Extract TimePicker
# T004: Extract DaySelector
# T005: Extract OptionCard

# After T003-T005 complete, create all section widgets in parallel:
# T006: Create TimeSection
# T007: Create DaySection
# T008: Create NameSection
# T009: Create MissionSection
# T010: Create OptionsSection
# T011: Create SaveSection
```

## Notes
- **NO TESTS in MVP** - Focus on implementation only
- [P] tasks = different files, no dependencies
- Preserve all existing alarm functionality
- All widgets MUST use Theme.of(context) (no hardcoded colors/fonts)
- Commit after each major phase (after T005, after T011, after T019, after T024)
- Manual verification replaces automated tests (T021, T022)

## Constitution Compliance Checklist
- [x] All shared widgets in lib/shared/widgets/ (Feature-First Architecture)
- [x] All alarm sections in lib/features/alarm/presentation/widgets/ (Feature-First Architecture)
- [x] No hardcoded colors, fonts, or spacing (UI/Theming requirement)
- [x] All existing alarm functionality preserved (FR-001)
- [x] Code formatted with dart format . (Code Quality)
- [x] No analyzer errors with flutter analyze (Code Quality)
