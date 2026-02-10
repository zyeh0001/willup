import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Data for mission preview cards on onboarding page 2.
class MissionPreviewData {
  const MissionPreviewData({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
}

/// Mission preview card widget for onboarding.
class MissionPreviewCard extends StatelessWidget {
  const MissionPreviewCard({
    super.key,
    required this.data,
  });

  final MissionPreviewData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.s4),
      decoration: BoxDecoration(
        color: AppColors.surfaceA20,
        borderRadius: BorderRadius.circular(AppTokens.rXl),
        border: Border.all(
          color: AppColors.surfaceA30,
          width: AppTokens.borderWidth,
        ),
      ),
      child: Row(
        children: [
          // Icon container
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: data.iconColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppTokens.rLg),
            ),
            child: Icon(
              data.icon,
              color: data.iconColor,
              size: 24,
            ),
          ),
          const SizedBox(width: AppTokens.s4),
          // Text content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    fontSize: AppTokens.fontLg,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.description,
                  style: TextStyle(
                    fontSize: AppTokens.fontSm,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          // Arrow
          Icon(
            Icons.chevron_right,
            color: AppColors.surfaceA50,
            size: 24,
          ),
        ],
      ),
    );
  }
}

/// Pre-defined mission previews for onboarding.
const List<MissionPreviewData> onboardingMissions = [
  MissionPreviewData(
    icon: Icons.vibration,
    iconColor: AppColors.missionShake,
    title: 'Shake',
    description: 'Shake your phone 20 times',
  ),
  MissionPreviewData(
    icon: Icons.gesture,
    iconColor: AppColors.missionShape,
    title: 'Draw',
    description: 'Trace the pattern shown',
  ),
  MissionPreviewData(
    icon: Icons.camera_alt,
    iconColor: AppColors.missionSelfie,
    title: 'Selfie',
    description: 'Take a picture with a smile',
  ),
];
