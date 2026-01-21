import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Reusable mission chip widget that displays a selected mission
/// with icon, name, config summary, and optional remove button
class MissionChip extends StatelessWidget {
  /// Mission color for background and border
  final Color color;

  /// Mission icon
  final IconData icon;

  /// Mission name/title
  final String name;

  /// Optional configuration summary (e.g., "50 times", "With mirror")
  final String? configSummary;

  /// Callback when remove button is tapped
  final VoidCallback? onRemove;
  final VoidCallback? onTap;

  const MissionChip({
    super.key,
    required this.color,
    required this.icon,
    required this.name,
    this.configSummary,
    this.onRemove,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppTokens.s3,
          vertical: AppTokens.s2,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: AppTokens.radiusPill,
          border: Border.all(
            color: color.withValues(alpha: 0.4),
            width: AppTokens.borderWidthStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppTokens.iconMd, color: color),
            SizedBox(width: AppTokens.s2),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                if (configSummary != null) ...[
                  SizedBox(height: AppTokens.s1 / 2), // 2px spacing
                  Text(
                    configSummary!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColorsNew.foregroundMuted,
                      fontSize: AppTokens.fontXs,
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
            if (onRemove != null) ...[
              SizedBox(width: AppTokens.s2),
              GestureDetector(
                onTap: onRemove,
                child: Icon(
                  Icons.close,
                  size: AppTokens.icon2Xs,
                  color: AppColorsNew.foregroundMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Add mission button widget with consistent styling
class AddMissionButton extends StatelessWidget {
  /// Callback when button is tapped
  final VoidCallback onTap;

  /// Button text (default: "Add Mission")
  final String label;

  const AddMissionButton({
    super.key,
    required this.onTap,
    this.label = 'Add Mission',
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppTokens.s3,
          vertical: AppTokens.s2,
        ),
        decoration: BoxDecoration(
          color: AppColorsNew.surface100,
          borderRadius: AppTokens.radiusPill,
          border: Border.all(
            color: AppColorsNew.borderStrong,
            width: AppTokens.borderWidthStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add,
              size: AppTokens.iconMd,
              color: AppColorsNew.foregroundMuted,
            ),
            SizedBox(width: AppTokens.s1),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColorsNew.foregroundMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
