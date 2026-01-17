## ADDED Requirements
### Requirement: Accent color palette selection
The system SHALL allow users to select a single accent color from a fixed palette in Settings.

#### Scenario: Palette options and ordering
- **WHEN** the user views the accent color selector
- **THEN** the system shows the palette in this order:
  - Mint Focus (Current) (#77DAC8)
  - Morning Volt (#C0FF02)
  - Sunrise Orange (#FF9100)
  - Cyber Violet (#E040FB)
  - Alarm Red (#FF4081)
  - Lucid Blue (#448AFF)

#### Scenario: Default selection on fresh install
- **WHEN** the app is launched on a fresh install
- **THEN** the selected accent color defaults to Mint Focus (Current) (#77DAC8)

#### Scenario: Selection persistence
- **WHEN** the user selects a different accent color
- **THEN** the system persists the selection and restores it on next launch

### Requirement: Accent color applied across the app theme
The system SHALL apply the selected accent color and its variants to all theme-driven accent usages.

#### Scenario: Theme accent usage
- **WHEN** the accent color changes
- **THEN** components that rely on the app theme (buttons, highlights, chips, navigation accents) render using the updated accent color
