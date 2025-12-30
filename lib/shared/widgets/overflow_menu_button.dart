import 'package:flutter/material.dart';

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
      color: backgroundColor ??
          Theme.of(context).colorScheme.surfaceContainerHigh,
      elevation: 8,
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      itemBuilder: (context) => items.map((item) {
        return PopupMenuItem<String>(
          value: item.value,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.icon != null) ...[
                Icon(item.icon, size: 20),
                const SizedBox(width: 12),
              ],
              Text(item.label),
            ],
          ),
        );
      }).toList(),
    );
  }
}
