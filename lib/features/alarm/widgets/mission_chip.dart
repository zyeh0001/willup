import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';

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

  const MissionChip({
    super.key,
    required this.color,
    required this.icon,
    required this.name,
    this.configSummary,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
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
                const SizedBox(height: 2),
                Text(
                  configSummary!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.surfaceA60,
                        fontSize: 11,
                        height: 1.2,
                      ),
                ),
              ],
            ],
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onRemove,
              child: Icon(
                Icons.close,
                size: 18,
                color: AppColors.surfaceA60,
              ),
            ),
          ],
        ],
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceA20,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.surfaceA40,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add,
              size: 20,
              color: AppColors.surfaceA60,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.surfaceA60,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
