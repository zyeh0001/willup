import 'package:shared_preferences/shared_preferences.dart';

/// Repository for managing onboarding state persistence.
class OnboardingRepository {
  OnboardingRepository(this._prefs);

  final SharedPreferences _prefs;

  /// SharedPreferences key for onboarding completion state.
  static const String _completedKey = 'willup.onboarding.completed';

  /// Returns true if onboarding has been completed.
  bool get hasCompletedOnboarding => _prefs.getBool(_completedKey) ?? false;

  /// Marks onboarding as completed.
  Future<void> completeOnboarding() async {
    await _prefs.setBool(_completedKey, true);
  }

  /// Resets onboarding state (for testing or re-onboarding).
  Future<void> resetOnboarding() async {
    await _prefs.remove(_completedKey);
  }
}
