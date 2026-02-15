import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/onboarding/data/onboarding_repository.dart';

/// Provider for SharedPreferences instance.
/// Must be overridden in main.dart with the actual instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

/// Provider for OnboardingRepository.
final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return OnboardingRepository(prefs);
});

/// Provider that returns whether onboarding has been completed.
final onboardingCompletedProvider = Provider<bool>((ref) {
  final repository = ref.watch(onboardingRepositoryProvider);
  return repository.hasCompletedOnboarding;
});

/// Notifier for completing onboarding.
final onboardingNotifierProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    final repository = ref.watch(onboardingRepositoryProvider);
    return repository.hasCompletedOnboarding;
  }

  /// Marks onboarding as completed and updates state.
  Future<void> completeOnboarding() async {
    final repository = ref.read(onboardingRepositoryProvider);
    await repository.completeOnboarding();
    state = true;
    // Invalidate the simple provider so router redirect picks up the change
    ref.invalidate(onboardingCompletedProvider);
  }
}
