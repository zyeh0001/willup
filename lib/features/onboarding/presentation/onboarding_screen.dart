import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/onboarding/presentation/widgets/mock_alarm_card.dart';
import 'package:willup/features/onboarding/presentation/widgets/mock_mode_cards.dart';
import 'package:willup/features/onboarding/presentation/widgets/mission_preview_card.dart';
import 'package:willup/features/onboarding/presentation/widgets/page_indicator.dart';
import 'package:willup/features/onboarding/providers/onboarding_provider.dart';

/// Main onboarding screen with 3-page PageView.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _totalPages = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: AppTokens.durationSlow,
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  Future<void> _completeOnboarding() async {
    await ref.read(onboardingNotifierProvider.notifier).completeOnboarding();
    if (mounted) {
      context.go('/alarms');
    }
  }

  String get _buttonText {
    switch (_currentPage) {
      case 0:
        return 'Next';
      case 1:
        return 'Continue';
      default:
        return 'Get Started';
    }
  }

  String get _skipText {
    return _currentPage == 0 ? 'Skip Intro' : 'Skip';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColorsNew.bg,
      body: Stack(
        children: [
          // Subtle teal gradient glow from top center (like mode_session_screen)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.4),
                  radius: 1.2,
                  colors: [
                    AppColorsNew.brand.withValues(alpha: 0.1),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.7],
                ),
              ),
            ),
          ),
          // Main content
          SafeArea(
            child: Column(
              children: [
                // Top bar with Skip button (top right)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.s5,
                    vertical: AppTokens.s2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _completeOnboarding,
                        child: Text(
                          _skipText,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppTokens.fontBase,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Page content
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    children: const [
                      _Page1Content(),
                      _Page2Content(),
                      _Page3Content(),
                    ],
                  ),
                ),

                // Bottom section
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.s6,
                    AppTokens.s4,
                    AppTokens.s6,
                    AppTokens.s8,
                  ),
                  child: Column(
                    children: [
                      // Page indicator
                      PageIndicator(
                        pageCount: _totalPages,
                        currentPage: _currentPage,
                      ),

                      const SizedBox(height: AppTokens.s6),

                      // Action button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _nextPage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryA10,
                            foregroundColor: AppColors.textOnPrimary,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppTokens.s4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppTokens.rXl,
                              ),
                            ),
                            elevation: 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _buttonText,
                                style: const TextStyle(
                                  fontSize: AppTokens.fontLg,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (_currentPage == _totalPages - 1) ...[
                                const SizedBox(width: AppTokens.s2),
                                const Icon(Icons.arrow_forward, size: 20),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 1: Train your will
class _Page1Content extends StatelessWidget {
  const _Page1Content();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.s6),
        child: Column(
          children: [
            const SizedBox(height: AppTokens.s4),

            // Mock alarm card (phone frame style)
            const MockAlarmCard(),

            const SizedBox(height: AppTokens.s8),

            // Headline
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                  letterSpacing: -0.5,
                ),
                children: [
                  const TextSpan(
                    text: 'Train your will,\n',
                    style: TextStyle(color: AppColors.textPrimary),
                  ),
                  TextSpan(
                    text: 'Own your morning',
                    style: TextStyle(color: AppColors.primaryA10),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTokens.s4),

            // Body text
            Text(
              'Stop snoozing and start doing. Complete missions to wake up your mind and body.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTokens.fontLg,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Page 2: Defeat the Snooze
class _Page2Content extends StatelessWidget {
  const _Page2Content();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.s6),
        child: Column(
          children: [
            const SizedBox(height: AppTokens.s6),

            // Headline
            const Text(
              'Defeat the Snooze',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),

            const SizedBox(height: AppTokens.s3),

            // Body text
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
              child: Text(
                'Complete interactive missions to dismiss your alarm and jumpstart your day.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTokens.fontLg,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),

            const SizedBox(height: AppTokens.s8),

            // Mission cards
            ...onboardingMissions.map(
              (mission) => Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.s4),
                child: MissionPreviewCard(data: mission),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Page 3: Master Your Time
class _Page3Content extends StatelessWidget {
  const _Page3Content();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.s6),
        child: Column(
          children: [
            const SizedBox(height: AppTokens.s2),

            // Mock mode cards
            const MockModeCards(),

            const SizedBox(height: AppTokens.s6),

            // Headline
            const Text(
              'Master Your Time',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),

            const SizedBox(height: AppTokens.s3),

            // Body text
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
              child: Text(
                'Use custom modes to block distractions and find your flow state instantly.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTokens.fontLg,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
