# Capability: modes-audio-external

**Scope:** Modes Audio - External Music
**Type:** New Capability
**Related Capabilities:** modes-settings-page

## Overview

Extends mode audio options to support external music sources (Spotify, system audio, etc.) by reusing the existing Sleep Timer media controller integration. Includes automatic stop behavior when mode sessions end.

## ADDED Requirements

### Requirement: External Music Option in Mode Audio Settings

Mode audio settings SHALL include an "External Music Source" option alongside existing white noise options.

**Priority:** P0
**Rationale:** Users want to listen to their preferred music during modes, not just white noise

#### Scenario: User configures audio for any mode type

**Given** user is editing a mode (Sleep, Focus, or Custom)
**When** user views the audio settings section
**Then** audio options include:
  - None / Off
  - White Noise
  - External Music Source
**And** selecting "External Music Source" opens the same selector used in Sleep Timer

### Requirement: Reuse Sleep Timer Media Integration

External music selection SHALL leverage the existing Sleep Timer media controller and integration logic.

**Priority:** P0
**Rationale:** Avoids code duplication; Sleep Timer already handles platform-specific media control

#### Scenario: External music selector matches Sleep Timer

**Given** user selects "External Music Source" in mode audio settings
**When** the selector UI opens
**Then** the available options and behavior match Sleep Timer's external music selector
**And** the same platform integrations (Spotify, system audio, etc.) are used

### Requirement: Store External Music Selection in Mode Model

The Mode model SHALL persist the user's external music selection.

**Priority:** P0
**Rationale:** User preferences must survive app restarts

#### Scenario: External music selection is saved

**Given** user selects external music as the audio source
**When** user saves the mode
**Then** the mode's `externalMusicSource` field stores the selection
**And** the mode can be deserialized with this field intact

### Requirement: Auto-Stop External Music on Session End

When a mode session ends, external music SHALL stop automatically if external music was the selected audio source.

**Priority:** P0
**Rationale:** Prevents music from continuing to play after the mode is complete

#### Scenario: External music stops on natural session end

**Given** a mode session is running with external music playing
**When** the session duration reaches zero (natural end)
**Then** the app invokes `MediaControllerService.stopAllMedia()`
**And** external music playback stops

#### Scenario: External music stops on manual session stop

**Given** a mode session is running with external music playing
**And** the mode is not in strict mode
**When** user manually stops the session
**Then** the app invokes `MediaControllerService.stopAllMedia()`
**And** external music playback stops

#### Scenario: External music does not stop if not selected

**Given** a mode session is running with white noise or no audio
**When** the session ends (natural or manual)
**Then** the app does not invoke `MediaControllerService.stopAllMedia()`

### Requirement: External Music Available for All Mode Types

External music SHALL be available as an audio option for Sleep, Focus, and Custom modes.

**Priority:** P0
**Rationale:** No technical reason to restrict external music to specific mode types

#### Scenario: External music option appears for Sleep mode

**Given** user is editing Sleep mode
**When** user views audio settings
**Then** "External Music Source" option is available

#### Scenario: External music option appears for Focus mode

**Given** user is editing Focus mode
**When** user views audio settings
**Then** "External Music Source" option is available

#### Scenario: External music option appears for Custom mode

**Given** user is editing a custom mode
**When** user views audio settings
**Then** "External Music Source" option is available

## Technical Notes

- Add optional `externalMusicSource` field to Mode model (nullable for backward compatibility)
- Import and use `MediaControllerService` from `lib/features/sleep_timer/services/media_controller_service.dart`
- Hook into mode session end lifecycle (both natural and manual stop paths)
- Ensure `MediaControllerService.stopAllMedia()` is called only when `externalMusicSource` is non-null
