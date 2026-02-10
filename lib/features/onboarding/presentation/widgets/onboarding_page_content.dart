import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Data model for onboarding page content.
class OnboardingPageData {
  const OnboardingPageData({
    required this.icon,
    required this.iconColor,
    required this.headline,
    required this.body,
    this.secondaryIcons,
  });

  final IconData icon;
  final Color iconColor;
  final String headline;
  final String body;

  /// Optional secondary icons displayed in a row (for mission/modes pages).
  final List<IconData>? secondaryIcons;
}

/// Reusable page content widget for onboarding screens.
class OnboardingPageContent extends StatelessWidget {
  const OnboardingPageContent({
    super.key,
    required this.data,
  });

  final OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Main icon
          Container(
            width: AppTokens.s12,
            height: AppTokens.s12,
            decoration: BoxDecoration(
              color: data.iconColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              data.icon,
              size: AppTokens.icon5Xl,
              color: data.iconColor,
            ),
          ),

          // Secondary icons row (if present)
          if (data.secondaryIcons != null) ...[
            const SizedBox(height: AppTokens.s4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: data.secondaryIcons!.map((icon) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.s2,
                  ),
                  child: Container(
                    width: AppTokens.sizeIconContainerMd,
                    height: AppTokens.sizeIconContainerMd,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceA20,
                      borderRadius: BorderRadius.circular(AppTokens.rLg),
                    ),
                    child: Icon(
                      icon,
                      size: AppTokens.iconLg,
                      color: AppColors.primaryA10,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: AppTokens.s7),

          // Headline
          Text(
            data.headline,
            style: const TextStyle(
              fontSize: AppTokens.font3xl,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: AppTokens.s4),

          // Body text
          Text(
            data.body,
            style: const TextStyle(
              fontSize: AppTokens.fontLg,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
