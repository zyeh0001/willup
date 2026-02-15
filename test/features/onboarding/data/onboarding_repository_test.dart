import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/onboarding/data/onboarding_repository.dart';

void main() {
  group('OnboardingRepository', () {
    late SharedPreferences prefs;
    late OnboardingRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repository = OnboardingRepository(prefs);
    });

    test('hasCompletedOnboarding returns false by default', () {
      expect(repository.hasCompletedOnboarding, isFalse);
    });

    test(
      'hasCompletedOnboarding returns true after completeOnboarding',
      () async {
        await repository.completeOnboarding();
        expect(repository.hasCompletedOnboarding, isTrue);
      },
    );

    test('completeOnboarding persists to SharedPreferences', () async {
      await repository.completeOnboarding();

      // Create a new repository instance to verify persistence
      final newRepository = OnboardingRepository(prefs);
      expect(newRepository.hasCompletedOnboarding, isTrue);
    });

    test('resetOnboarding clears completion state', () async {
      await repository.completeOnboarding();
      expect(repository.hasCompletedOnboarding, isTrue);

      await repository.resetOnboarding();
      expect(repository.hasCompletedOnboarding, isFalse);
    });

    test('uses correct SharedPreferences key', () async {
      await repository.completeOnboarding();
      expect(prefs.getBool('willup.onboarding.completed'), isTrue);
    });
  });
}
