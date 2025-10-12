<!--
SYNC IMPACT REPORT

Version Change: 1.1.1 → 1.2.0
Constitution Type: MINOR (New principle added + material updates to existing principles)

Sections Modified:
- Principle V (MVP Simplicity) - UPDATED: Fixed mission types from 4 to 3 (removed water photo)
- Principle VI (NEW) - ADDED: Comprehensive Modes System Architecture principle
- Development Standards - UPDATED: Mode Implementation section with detailed modes feature specs
- Quality Gates - UPDATED: Added modes-specific checks for strict mode, quick start, app blocking

New Requirements:
- Modes system MUST support three mode types (Pre-Sleep, Focus, Custom)
- Modes MUST support scheduled OR timer-only activation
- Strict mode MUST persist through app termination
- Quick start MUST be available at top of modes page
- In-mode screen MUST hide pause/stop buttons in strict mode
- App blocking MUST trigger in-mode screen overlay
- Only 3 mission types allowed (shake, mirror selfie, repeat sentence)

Templates Status:
✅ spec-template.md - No changes needed, modes features will be specified in feature specs
✅ plan-template.md - No changes needed, modes implementation covered in quality gates
✅ tasks-template.md - No changes needed, applies to modes implementation tasks
⚠️ CLAUDE.md - REQUIRES UPDATE: Detailed UI specifications for modes and alarm features

Follow-up TODOs:
- Update CLAUDE.md with comprehensive modes feature details
- Update CLAUDE.md with detailed alarm UI specifications (day indicators, card layout)

Rationale: Adding new Modes System Architecture principle represents a MINOR version bump per governance policy. This principle is essential to the app's dual-feature architecture (mission alarms + modes) and was insufficiently covered in previous version. Also corrected mission types count to align with MVP scope.
-->

# WillUp Constitution

## Core Principles

### I. Feature-First Architecture

**Rule**: Every feature MUST be organized in a feature-first modular structure within `lib/features/`. Features MUST be self-contained with their own models, services, screens, and providers.

**Implementation**:
- Features live in `lib/features/{feature_name}/`
- Each feature contains: `models/`, `services/`, `screens/`, `providers/`, `widgets/`
- Shared utilities go in `lib/shared/` or `lib/core/`
- Cross-feature dependencies MUST be minimal and explicit
- Each feature MUST be independently testable

**Rationale**: Feature-first architecture ensures modularity, testability, and scalability as the app grows. It prevents tight coupling and makes it easier to understand, maintain, and refactor individual features without impacting others.

### II. Mission-Based Control Flow

**Rule**: Alarm dismissal MUST follow the mission-based flow with pause/resume behavior: `Alarm rings → User clicks "Start Mission" → Alarm pauses → User completes tasks → Tasks validated → Alarm stops`. If no mission activity detected within 30 seconds during pause, alarm MUST resume ringing. Users CANNOT dismiss alarms without completing all assigned missions.

**Implementation**:
- `AlarmScreen` MUST show "Snooze" (if configured) and "Start Mission" buttons when alarm rings
- When "Start Mission" clicked: alarm audio pauses, mission timer starts (30-second inactivity detection)
- If no mission activity detected in 30 seconds: alarm resumes ringing, user returns to `AlarmScreen`
- User MUST click "Start Mission" again to retry mission flow
- Back button, home button, and swipe gestures MUST be disabled during alarm
- Mission progress MUST be tracked and persisted across app lifecycle events
- Each mission MUST have clear completion criteria and validation mechanism
- Wake lock MUST be active during alarm to prevent screen sleep
- Only successful mission completion dismisses the alarm

**Rationale**: The mission-based control flow with pause/resume is the core value proposition of WillUp. The 30-second inactivity timeout prevents users from pausing the alarm indefinitely without completing missions, ensuring the app delivers on its promise to "train willpower" while giving users a fair opportunity to complete tasks without constant alarm noise.

### III. Test-First Development (no test requirements in MVP)

**Rule**: Tests MUST be written before implementation. Widget tests MUST cover UI flows, unit tests MUST cover business logic, and integration tests MUST verify critical alarm lifecycle scenarios.

**Implementation**:
- Write failing tests first (TDD: Red-Green-Refactor)
- Widget tests for all alarm and mission screens
- Unit tests for mission logic, validation algorithms, state management, and timers
- Integration tests for: alarm scheduling, alarm triggering, mission pause/resume flow, inactivity detection
- Minimum 70% code coverage for business logic (missions, alarms, validation)
- All PRs MUST include tests for new functionality

**Rationale**: Test-first development ensures code reliability, especially critical for an alarm app where failures could cause users to miss important events. TDD also drives better design by forcing consideration of testability upfront.

### IV. Platform-Native Integration

**Rule**: Platform-specific features (notifications, camera, accessibility) MUST use native Android/iOS capabilities through proper Flutter platform channels. Permissions MUST be requested with clear user-facing rationales.

**Implementation**:
- Use `flutter_local_notifications` for reliable alarm scheduling (alarms, pre-sleep notifications)
- Implement platform-specific permission handling for camera, notifications, and accessibility
- Android: Support background alarms via Foreground Service
- iOS: Handle notification permissions and background fetch appropriately
- All permissions MUST have user-facing explanations in the UI
- Platform-specific code MUST be isolated in `android/` and `ios/` directories

**Rationale**: Native platform integration is essential for reliability of alarm functionality. Users trust alarm apps with critical wake-up responsibilities, requiring robust platform-native implementations rather than Flutter-only solutions.

### V. MVP Simplicity & Future-Proofing

**Rule**: For MVP, AI validation services MUST be stubbed with simulated responses. Architecture MUST support future real API integration without breaking changes. Avoid premature optimization or features not in MVP scope.

**Implementation**:
- AI validation services use `Future.delayed` with random success simulation
- Service interfaces designed for future API drop-in replacement
- Affirmations hardcoded from pool of 10-20 sentences
- Voice validation uses speech-to-text + string similarity (≥70% match threshold)
- Focus on 3 core mission types only: shake (configurable target, default 50), mirror selfie (front-facing camera), repeat sentence (voice recording)
- NO additional mission types, modes, or features outside MVP scope

**Rationale**: MVP-first approach accelerates time to market while maintaining architecture that supports future enhancements. Stubbed AI services allow testing the user experience without costly API integrations, while interface-based design ensures seamless future upgrades.

### VI. Modes System Architecture

**Rule**: The modes system MUST support three mode types (Pre-Sleep, Focus, Custom) with flexible activation methods (scheduled OR timer-only), app blocking, white noise, do-not-disturb, and strict mode enforcement. Modes MUST persist across app lifecycle in strict mode.

**Implementation**:
- **Mode Types**: Pre-Sleep (prefilled config), Focus (prefilled config), Custom (user-defined)
- **Activation Methods**:
  - Scheduled modes: Fire notification at set time + days, user clicks notification to activate
  - Timer-only modes: No schedule, activated immediately via quick start
  - Scheduled modes can also be quick-started for one-time immediate activation
- **Mode Configuration**:
  - Name (prefilled based on type or custom)
  - Schedule (time + days) OR timer duration (mutually exclusive)
  - Blocked apps (requires accessibility permission)
  - White noise (audio + volume)
  - Do Not Disturb (silence notifications)
  - Strict mode (no pause/stop, persists through app termination)
- **In-Mode Screen Behavior**:
  - Shows current time OR countdown timer
  - White noise animation in corner
  - Pause/Stop buttons (hidden if strict mode enabled)
  - Mute button for white noise
  - Appears full-screen when user tries to open blocked app
  - Persists even if app terminated in background (strict mode only)
- **Quick Start**: Top section of modes page allowing immediate activation of any mode
- **Mode Cards**: Display next start time, duration, toggle for scheduled modes

**Rationale**: The modes system provides the second core value proposition of WillUp - helping users "own their morning" by supporting healthy sleep habits and focused work sessions. Strict mode persistence ensures the app cannot be bypassed during critical pre-sleep or focus periods, while quick start provides flexibility for ad-hoc mode usage.

## Development Standards

**State Management**:
- Use Riverpod for global state (alarm status, mission progress, user settings, mode states)
- Feature-based providers scoped to their feature modules
- Immutable models using `freezed` for data classes

**Navigation**:
- Use `go_router` for declarative routing
- Deep linking support for alarm triggers and pre-sleep mode notifications
- Guard routes that require alarm/mission completion

**UI/Theming**:
- ALL widgets and components MUST strictly follow the theme configured in `lib/app/theme/`
- Hardcoded colors, font sizes, or spacing values are FORBIDDEN
- Access theme values via `Theme.of(context)` or custom theme extensions
- Consistent Material Design with minimal bright theme (white/yellow/blue as per CLAUDE.md)
- Any deviation from theme MUST be justified and approved in PR review

**Mode Implementation**:
- **Modes Page**: Lists existing mode cards with preview (next start time, duration, toggle for scheduled modes), quick start section at top for immediate activation
- **Create/Edit Mode**: Configure mode type (Pre-Sleep/Focus/Custom), name (prefilled by type), schedule (time + days) OR timer-only (duration without schedule), blocked apps, white noise, do-not-disturb, strict mode
- **In-Mode Screen**: Full-screen UI showing current time or countdown, white noise animation in corner, pause/stop buttons (hidden in strict mode), mute button, appears when user tries to open blocked app
- **App Blocking**: Uses accessibility service (Android) or Screen Time API (iOS), triggers in-mode screen overlay when blocked app accessed
- **Strict Mode**: Removes pause/stop buttons, persists mode even if app terminated, only timer completion exits mode

**Code Quality**:
- Linting enforced via `flutter_lints` package
- Format code with `dart format .` before commits
- Run `flutter analyze` and fix all issues before PR
- Use `dart fix --apply` for auto-fixable issues

**Dependencies**:
- Minimize external dependencies (evaluate necessity for each package)
- Pin versions in `pubspec.yaml` to avoid breaking changes
- Document why each dependency is needed in CLAUDE.md

## Quality Gates

**Pre-Commit**:
- [ ] Code formatted (`dart format .`)
- [ ] No analyzer errors (`flutter analyze`)
- [ ] All tests passing (`flutter test`)

**Pre-PR**:
- [ ] Feature-first structure followed
- [ ] Tests written before implementation
- [ ] All UI components use theme values (no hardcoded colors/fonts/spacing)
- [ ] Mission pause/resume and inactivity detection implemented (if alarm-related)
- [ ] Platform permissions properly handled (camera, microphone, notifications, accessibility)
- [ ] No MVP scope creep (AI services remain stubbed, only 3 mission types)
- [ ] Code coverage ≥70% for business logic

**Pre-Release**:
- [ ] Integration tests verify alarm pause/resume lifecycle and 30-second timeout
- [ ] Modes system tested: scheduled activation, quick start, timer-only modes
- [ ] Strict mode persistence verified (survives app termination)
- [ ] App blocking overlay triggers when blocked apps accessed
- [ ] In-mode screen shows/hides pause/stop buttons correctly based on strict mode
- [ ] Platform-specific functionality tested on real devices (Android & iOS)
- [ ] Wake lock and notification persistence verified
- [ ] Mission completion flow tested end-to-end (all 3 mission types)
- [ ] Performance acceptable on mid-range devices (target: 60fps UI)

## Governance

**Amendment Process**:
1. Propose constitution change via PR to `.specify/memory/constitution.md`
2. Document rationale and impact in commit message
3. Update version following semantic versioning (MAJOR.MINOR.PATCH)
4. Propagate changes to dependent templates (spec, plan, tasks templates)
5. Requires approval from project maintainer

**Versioning Policy**:
- **MAJOR**: Principle removal, redefinition, or backward-incompatible governance changes
- **MINOR**: New principle added or existing principle materially expanded
- **PATCH**: Clarifications, typo fixes, wording improvements (no semantic change)

**Compliance Review**:
- All PRs MUST be reviewed against constitution principles
- `/plan` command includes Constitution Check section validating compliance
- Violations MUST be documented in Complexity Tracking with justification
- Unjustifiable complexity MUST be simplified before approval

**Runtime Guidance**:
- Use `CLAUDE.md` (or agent-specific file) for detailed development commands and patterns
- Constitution defines "what" and "why", agent files define "how"
- Constitution updates MUST sync with agent files to maintain consistency

**Version**: 1.2.0 | **Ratified**: 2025-10-06 | **Last Amended**: 2025-10-11
