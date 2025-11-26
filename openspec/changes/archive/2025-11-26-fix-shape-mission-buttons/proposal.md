# Proposal: fix-shape-mission-buttons

## Summary

Ensure that the Perfect Shape mission configuration screen displays "Try Now" and "Confirm" buttons consistently with other mission types (Selfie and Shake missions).

## Why

The shape mission configuration modal is missing the action buttons that allow users to:
- Test the mission before saving ("Try Now")
- Save the mission configuration to their alarm ("Confirm")

This creates an inconsistent user experience and prevents users from testing and saving shape missions properly.

## Motivation

- **Consistency**: All missions (Selfie, Shake, Shape) should have identical UI patterns
- **Usability**: Users need to test shape configurations before committing
- **Feature Completeness**: Shape mission is marked as implemented, but missing critical UI elements

## Scope

### In Scope

- Verify shape mission configuration properly displays buttons
- Fix any issues preventing buttons from rendering
- Ensure "Try Now" button navigates to preview mode
- Ensure "Confirm" button saves configuration and returns to caller

### Out of Scope

- Changing button styling or layout (already defined in `mission_detail_modal.dart`)
- Adding new functionality beyond existing button behavior
- Modifying other mission types

## Dependencies

### Existing Infrastructure

- `mission_detail_modal.dart` - Already implements button rendering
- `mission_configuration_sheet.dart` - Already wires up buttons for all missions
- Shape mission configuration widgets (already exist)
- Mission preview routing (already exists)

## Related Specs

- `missions` - Core mission configuration patterns
- `mission-preview` - Preview mode support

## Risks

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Breaking existing mission configurations | Low | High | Test all mission types after fix |
| Button callbacks not wired correctly | Medium | High | Verify navigation and save behavior |

## Open Questions

None - implementation pattern already established by other missions.
