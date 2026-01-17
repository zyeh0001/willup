## Why
Users want to personalize the app accent color while keeping the dark theme aesthetic.

## What Changes
- Add a fixed palette accent color selector in Settings.
- Persist the selected accent color and apply it across the app theme.
- Default to the current mint color on fresh install.

## Impact
- Affected specs: theme-accent-color (new)
- Affected code: theme system, settings UI, persistence layer
