import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Mock mode cards preview for onboarding page 3.
/// Shows stacked cards with Focus mode highlighted and on top.
class MockModeCards extends StatelessWidget {
  const MockModeCards({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 380,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Sleep timer card (top position, behind Focus)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Transform.rotate(
              angle: -0.035, // -2 degrees
              child: Transform.translate(
                offset: const Offset(0, 4),
                child: const _ModeCard(
                  icon: Icons.nightlight_round,
                  iconColor: Color(0xFF9F7AEA), // Purple
                  title: 'Sleep timer',
                  subtitle: '8h Goal',
                  chip: 'External music',
                  chipIcon: Icons.music_note,
                  isHighlighted: false,
                  scale: 1.0,
                  opacity: 1.0,
                ),
              ),
            ),
          ),

          // Custom mode card (bottom position, behind Focus)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Transform.rotate(
              angle: 0.035, // 2 degrees
              child: Transform.translate(
                offset: const Offset(0, -4),
                child: const _ModeCard(
                  icon: Icons.tune,
                  iconColor: Color(0xFF68D391), // Green
                  title: 'Custom',
                  subtitle: 'Your rules',
                  isHighlighted: false,
                  scale: 0.95,
                  opacity: 0.6,
                ),
              ),
            ),
          ),

          // Focus mode card (center, on top of all others)
          Positioned(
            top: 130,
            left: 0,
            right: 0,
            child: const _ModeCard(
              icon: Icons.school,
              iconColor: Color(0xFF60A5FA), // Blue
              title: 'Focus',
              subtitle: '50 min',
              chips: [
                _ChipData('Strict', Icons.lock, true),
                _ChipData('6 blocked', Icons.block, false),
              ],
              isHighlighted: true,
              scale: 1.05,
              opacity: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipData {
  const _ChipData(this.label, this.icon, this.isWarning);
  final String label;
  final IconData icon;
  final bool isWarning;
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.chip,
    this.chipIcon,
    this.chips,
    required this.isHighlighted,
    this.scale = 1.0,
    this.opacity = 1.0,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? chip;
  final IconData? chipIcon;
  final List<_ChipData>? chips;
  final bool isHighlighted;
  final double scale;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    // Use different background colors for depth effect
    final backgroundColor = const Color(0xFF1C1C1E); // card-dark from design

    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: AppTokens.s6),
          padding: EdgeInsets.all(isHighlighted ? AppTokens.s5 : AppTokens.s4),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppTokens.rXl),
            border: Border.all(
              color: AppColors.surfaceA40,
              width: 1,
            ),
            boxShadow: isHighlighted
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                      spreadRadius: 2,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Icon
                  Container(
                    width: isHighlighted ? 48 : 40,
                    height: isHighlighted ? 48 : 40,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppTokens.rLg),
                    ),
                    child: Icon(
                      icon,
                      color: iconColor,
                      size: isHighlighted ? 28 : 24,
                    ),
                  ),
                  const SizedBox(width: AppTokens.s3),
                  // Title and subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: isHighlighted
                                ? AppTokens.fontXl
                                : AppTokens.fontLg,
                            fontWeight:
                                isHighlighted ? FontWeight.bold : FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: AppTokens.fontBase,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // More icon
                  Icon(
                    Icons.more_vert,
                    color: AppColors.surfaceA50,
                    size: 20,
                  ),
                ],
              ),

              // Single chip (for Sleep timer mode)
              if (chip != null) ...[
                const SizedBox(height: AppTokens.s3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.s2,
                    vertical: AppTokens.s1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceA30,
                    borderRadius: BorderRadius.circular(AppTokens.rMd),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (chipIcon != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            chipIcon,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      Text(
                        chip!,
                        style: TextStyle(
                          fontSize: AppTokens.fontXs,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Multiple chips (for Focus mode)
              if (chips != null && chips!.isNotEmpty) ...[
                const SizedBox(height: AppTokens.s3),
                Row(
                  children: chips!.map((chipData) {
                    return Padding(
                      padding: const EdgeInsets.only(right: AppTokens.s2),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.s3,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: chipData.isWarning
                              ? const Color(0xFF92400E).withValues(alpha: 0.3)
                              : AppColors.surfaceA30,
                          borderRadius: BorderRadius.circular(AppTokens.rMd),
                          border: Border.all(
                            color: chipData.isWarning
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.3)
                                : AppColors.surfaceA40,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              chipData.icon,
                              size: 14,
                              color: chipData.isWarning
                                  ? const Color(0xFFF59E0B)
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              chipData.label,
                              style: TextStyle(
                                fontSize: AppTokens.fontXs,
                                fontWeight: FontWeight.w600,
                                color: chipData.isWarning
                                    ? const Color(0xFFF59E0B)
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
