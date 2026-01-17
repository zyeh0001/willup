import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// A menu item for the overflow menu
class OverflowMenuItem {
  const OverflowMenuItem({required this.value, required this.label, this.icon});

  final String value;
  final String label;
  final IconData? icon;
}

/// Shared overflow menu button (three-dot menu) used across the app
///
/// This component provides consistent styling and behavior for overflow menus
/// in both Alarms and Modes features.
///
/// Uses design tokens for consistent styling:
/// - 8px border radius
/// - 0 elevation (uses border instead)
/// - Token-based padding and icon sizes
class OverflowMenuButton extends StatelessWidget {
  const OverflowMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.backgroundColor,
  });

  final List<OverflowMenuItem> items;
  final ValueChanged<String> onSelected;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      onSelected: onSelected,
      color: backgroundColor ?? AppColorsNew.surface200,
      elevation: 0, // No elevation per design system
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppTokens.radiusButton,
        side: const BorderSide(
          color: AppColorsNew.borderDefault,
          width: AppTokens.borderWidth,
        ),
      ),
      itemBuilder: (context) => items.map((item) {
        return PopupMenuItem<String>(
          value: item.value,
          padding: EdgeInsets.symmetric(
            horizontal: AppTokens.s4,
            vertical: AppTokens.s3,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.icon != null) ...[
                Icon(
                  item.icon,
                  size: AppTokens.iconMd,
                  color: AppColorsNew.foregroundLight,
                ),
                SizedBox(width: AppTokens.s3),
              ],
              Text(
                item.label,
                style: const TextStyle(
                  color: AppColorsNew.foreground,
                  fontSize: AppTokens.fontBase,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
