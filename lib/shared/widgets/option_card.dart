import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Universal configuration card for settings and options
/// Supports multiple patterns:
/// 1. Icon + title + subtitle + custom trailing widget (e.g., switch, chevron)
/// 2. Icon + title + subtitle only (no trailing)
/// 3. Title + subtitle + custom trailing (no icon)
/// 4. Custom subtitle color (e.g., AppColors.surfaceA60)
/// 5. Error state with red border decoration and error message below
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
    this.errorText,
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
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = Card(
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
        leading: icon != null
            ? Icon(
                icon,
                size: iconSize,
                color: hasError ? theme.colorScheme.error : null,
              )
            : null,
        title: Text(
          title,
          style: hasError
              ? TextStyle(color: theme.colorScheme.error)
              : null,
        ),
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

    // If there's error text, show it below the card
    if (errorText != null && errorText!.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card,
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 4),
            child: Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      );
    }

    return card;
  }
}
