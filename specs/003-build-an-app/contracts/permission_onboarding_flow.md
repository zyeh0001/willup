# Contract: App Blocker Permission Onboarding Flow

## Screen Sequence
1. **App Blocker Intro Sheet**
   - Shows summary of why permissions are needed.
   - Primary button `Grant Permissions`.
2. **Usage Access Prompt**
   - Native intent: `Settings.ACTION_USAGE_ACCESS_SETTINGS`.
   - Expected result callback: `usageAccessGranted: bool`.
3. **Notification Listener Prompt**
   - Native intent: `Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS`.
   - Result callback: `notificationListenerGranted: bool`.
4. **Accessibility Service Prompt**
   - Native intent: `Settings.ACTION_ACCESSIBILITY_SETTINGS` with direct focus on WillUp service.
   - Result callback: `accessibilityGranted: bool`.
5. **Completion Screen**
   - Shows checklist of granted permissions.
   - CTA `Continue` returns to App Blocker picker.

## Interactions
- If any permission is denied, display inline guidance with link `Open Settings` that replays the specific intent.
- Users can dismiss the flow; doing so leaves the toggle off and surfaces a snack bar `Permissions required to enable App Blocker`.
- When all permissions granted, automatically toggle App Blocker on and save state when user taps `Save` on the picker screen.

## Telemetry
- Log events `app_blocker_permission_step_start`, `app_blocker_permission_step_complete`, `app_blocker_permission_cancel`, `app_blocker_permission_success` with `step` parameter (`usage`, `notification`, `accessibility`).
