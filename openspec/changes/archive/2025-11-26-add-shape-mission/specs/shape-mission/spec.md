# shape-mission Specification

## Purpose

Provides a shape-drawing mission type where users must draw a selected shape (circle, triangle, or square) in one continuous stroke to dismiss their alarm. The mission validates drawings using offline geometric analysis with configurable accuracy thresholds.

## ADDED Requirements

### Requirement: Shape Mission Execution

The system SHALL provide a shape-drawing mission execution screen that allows users to draw shapes on a blank canvas to complete alarm dismissal missions.

#### Scenario: User starts shape mission from alarm

- **WHEN** alarm is ringing and user taps "Start Mission" with a shape mission configured
- **THEN** the system navigates to shape execution screen with blank drawing canvas
- **AND** displays target shape indicator (e.g., "Draw a circle")
- **AND** starts 30-second idle timer

#### Scenario: User draws shape on canvas

- **WHEN** user touches canvas and begins drawing
- **THEN** the system captures touch points in real-time
- **AND** renders stroke path on canvas using CustomPainter
- **AND** resets idle timer on each touch event
- **AND** drawing uses a single continuous stroke (no lifting finger)

#### Scenario: User lifts finger after drawing

- **WHEN** user completes stroke by lifting finger from canvas
- **THEN** the system immediately validates the drawn shape
- **AND** displays accuracy score to user
- **AND** if score >= threshold, navigates to success screen
- **AND** if score < threshold, shows failure feedback and allows retry

#### Scenario: Shape mission timeout

- **WHEN** 30 seconds pass without touch activity
- **THEN** the system pauses mission, resumes alarm ringing
- **AND** navigates back to alarm ringing screen

### Requirement: Shape Configuration

The system SHALL support configurable shape selection and passing score thresholds.

#### Scenario: User configures eligible shapes

- **WHEN** user opens shape mission configuration modal
- **THEN** the system displays shape options: Circle, Triangle, Square
- **AND** user can select any combination of shapes (multi-select)
- **AND** at least one shape must be selected to save

#### Scenario: User selects random shape option

- **WHEN** user selects "Random" in shape configuration
- **THEN** all three shapes become eligible
- **AND** system randomly selects one shape at mission start

#### Scenario: User configures passing score

- **WHEN** user opens shape mission configuration modal
- **THEN** the system displays passing score options: 60%, 70%, 80%, 90%
- **AND** user can select exactly one threshold
- **AND** default threshold is 70%

#### Scenario: Shape selection at mission start

- **GIVEN** user configured shapes [circle, triangle]
- **WHEN** shape mission starts
- **THEN** system randomly selects one eligible shape
- **AND** displays selected shape name to user

### Requirement: Shape Validation Algorithm

The system SHALL validate drawn shapes using geometric point-distance matching with normalization.

#### Scenario: Stroke normalization - position

- **WHEN** user completes a stroke
- **THEN** the system translates stroke points to center at origin (0, 0)
- **AND** uses centroid of all points as center reference

#### Scenario: Stroke normalization - scale

- **WHEN** stroke is centered
- **THEN** the system scales stroke to fit unit bounding box
- **AND** preserves aspect ratio during scaling

#### Scenario: Stroke normalization - rotation (for circle)

- **WHEN** validating circle shape
- **THEN** rotation normalization is skipped (circles are rotation-invariant)

#### Scenario: Stroke normalization - rotation (for triangle/square)

- **WHEN** validating triangle or square shape
- **THEN** the system rotates stroke to best match ideal shape orientation
- **AND** tests multiple rotation angles to find best fit

#### Scenario: Point resampling

- **WHEN** stroke is normalized
- **THEN** the system resamples stroke to fixed number of points (e.g., 64 points)
- **AND** points are evenly distributed along stroke path

#### Scenario: Distance matching calculation

- **WHEN** stroke is resampled
- **THEN** the system computes average point-to-point distance against ideal shape
- **AND** lower distance = higher accuracy score
- **AND** score is normalized to 0-100% range

#### Scenario: Circle validation

- **WHEN** target shape is circle
- **THEN** ideal shape is a unit circle centered at origin
- **AND** validation measures how closely points follow circular path

#### Scenario: Triangle validation

- **WHEN** target shape is triangle
- **THEN** ideal shape is equilateral triangle inscribed in unit circle
- **AND** validation measures point distance from triangle edges

#### Scenario: Square validation

- **WHEN** target shape is square
- **THEN** ideal shape is unit square centered at origin
- **AND** validation measures point distance from square edges

### Requirement: Shape Mission Visual Feedback

The system SHALL provide real-time visual feedback during shape drawing.

#### Scenario: Canvas display

- **WHEN** shape mission screen loads
- **THEN** screen displays blank canvas area (dark background per theme)
- **AND** canvas occupies majority of screen height
- **AND** target shape instruction shown above canvas (e.g., "Draw a circle")

#### Scenario: Stroke rendering

- **WHEN** user draws on canvas
- **THEN** stroke is rendered in real-time following finger position
- **AND** stroke uses visible color (theme accent color)
- **AND** stroke width is consistent (e.g., 4-6 pixels)

#### Scenario: Accuracy score display - success

- **WHEN** validation completes with score >= threshold
- **THEN** screen displays score (e.g., "85% - Great!")
- **AND** shows success indicator (checkmark or green highlight)
- **AND** plays success haptic feedback (optional)
- **AND** navigates to success screen after brief delay (500ms)

#### Scenario: Accuracy score display - failure

- **WHEN** validation completes with score < threshold
- **THEN** screen displays score (e.g., "52% - Try again")
- **AND** shows failure indicator (red highlight)
- **AND** triggers haptic feedback (vibration)
- **AND** clears canvas for retry after brief delay (800ms)

#### Scenario: Target shape hint (optional)

- **WHEN** shape mission screen loads
- **THEN** screen may display faint outline of target shape as guide
- **OR** screen displays only text instruction without visual guide

### Requirement: Shape Mission Model

The system SHALL provide a ShapeMission model following existing mission model patterns.

#### Scenario: ShapeMission factory constructor

- **WHEN** creating shape mission
- **THEN** MissionRequirement.shape() constructor is available
- **AND** accepts eligibleShapes parameter (list of ShapeType)
- **AND** accepts passingScore parameter (double 0.6-0.9)
- **AND** accepts inactivityTimeoutSeconds (default 30)

#### Scenario: ShapeType enum

- **WHEN** defining shape types
- **THEN** ShapeType enum includes: circle, triangle, square

#### Scenario: Shape mission serialization

- **WHEN** shape mission is saved to alarm
- **THEN** mission serializes to JSON correctly
- **AND** deserializes back to ShapeMission with same configuration

### Requirement: Shape Mission Preview Mode

The system SHALL support shape mission preview without alarm context.

#### Scenario: User previews shape mission from missions page

- **WHEN** user taps "Try Now" button in Shape mission detail modal
- **THEN** system navigates to shape execution screen in preview mode
- **AND** shape detection works identically to alarm mode
- **AND** idle timer and alarm pause logic are skipped

#### Scenario: Shape mission preview completion

- **WHEN** user completes shape mission in preview mode
- **THEN** system shows mission success screen
- **AND** success screen returns to missions page
- **AND** no alarm dismissal occurs

### Requirement: Shape Validator Service

The system SHALL provide a ShapeValidator service for geometric shape matching.

#### Scenario: Validate method signature

- **WHEN** ShapeValidator is instantiated
- **THEN** provides `Future<ShapeValidationResult> validate(List<Offset> points, ShapeType target, double threshold)` method
- **AND** returns ShapeValidationResult with score and passed boolean

#### Scenario: Validation performance

- **WHEN** validation is triggered
- **THEN** validation completes in <100ms
- **AND** validation runs synchronously on main thread (fast enough)
- **AND** no network calls or external dependencies

#### Scenario: Empty stroke handling

- **WHEN** stroke has fewer than 10 points
- **THEN** validation returns score of 0
- **AND** passed = false

### Requirement: Shape Mission Integration

The system SHALL integrate shape mission with existing mission orchestration.

#### Scenario: Shape mission in sequential flow

- **GIVEN** alarm has missions [selfie, shape, shake]
- **WHEN** user completes selfie mission
- **THEN** system navigates to shape mission execution screen
- **WHEN** user completes shape mission
- **THEN** system navigates to shake mission execution screen

#### Scenario: Shape mission routing

- **WHEN** mission orchestrator determines next mission is shape type
- **THEN** system navigates to `/missions/execute/shape`
- **AND** passes shape configuration via route extras
