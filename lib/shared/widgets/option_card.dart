import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Universal configuration card for settings and options
/// Supports multiple patterns:
/// 1. Icon + title + subtitle + custom trailing widget (e.g., switch, chevron)
/// 2. Icon + title + subtitle only (no trailing)
/// 3. Title + subtitle + custom trailing (no icon)
/// 4. Custom subtitle color (e.g., AppColors.surfaceA60)
/// 5. Error state with red border decoration
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.subtitleColor = AppColors.surfaceA60,
    this.margin,
    this.iconSize,
    this.backgroundColor,
    this.hasError = false,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? subtitleColor;
  final EdgeInsetsGeometry? margin;
  final double? iconSize;
  final Color? backgroundColor;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: backgroundColor ?? theme.cardColor,
      margin: margin ?? const EdgeInsets.all(4),
      shape: hasError
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: theme.colorScheme.error,
                width: 2,
              ),
            )
          : null,
      child: ListTile(
        leading: icon != null ? Icon(icon, size: iconSize) : null,
        title: Text(title),
        subtitle: subtitle != null
            ? Text(
                subtitle!,
                style: subtitleColor != null
                    ? TextStyle(color: subtitleColor)
                    : null,
              )
            : null,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
