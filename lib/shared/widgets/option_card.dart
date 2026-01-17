import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Universal configuration card for settings and options
/// Supports multiple patterns:
/// 1. Icon + title + subtitle + custom trailing widget (e.g., switch, chevron)
/// 2. Icon + title + subtitle only (no trailing)
/// 3. Title + subtitle + custom trailing (no icon)
/// 4. Custom subtitle color (defaults to foregroundLight)
/// 5. Error state with red border decoration and error message below
///
/// Uses design tokens for consistent styling:
/// - 12px border radius
/// - 1px border with borderDefault color
/// - 0 elevation (flat design)
/// - Surface layering for backgrounds
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.subtitleColor,
    this.margin,
    this.iconSize,
    this.backgroundColor,
    this.hasError = false,
    this.errorText,
    this.flat = false,
    this.contentPadding,
    this.elevation,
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
  final bool flat;
  final EdgeInsetsGeometry? contentPadding;
  final double? elevation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Determine background color based on flat mode and custom backgroundColor
    final Color cardColor = flat
        ? AppColorsNew.transparent
        : (backgroundColor ?? AppColorsNew.surface75);

    // Determine border based on error state and flat mode
    final ShapeBorder cardShape = hasError
        ? RoundedRectangleBorder(
            borderRadius: AppTokens.radiusCard,
            side: BorderSide(
              color: theme.colorScheme.error,
              width: AppTokens.borderWidthStrong,
            ),
          )
        : (flat
            ? const RoundedRectangleBorder()
            : RoundedRectangleBorder(
                borderRadius: AppTokens.radiusCard,
                side: const BorderSide(
                  color: AppColorsNew.borderDefault,
                  width: AppTokens.borderWidth,
                ),
              ));

    final card = Card(
      color: cardColor,
      margin: margin ?? const EdgeInsets.all(AppTokens.s1),
      elevation: 0, // No elevation per design system
      shadowColor: AppColorsNew.transparent,
      surfaceTintColor: AppColorsNew.transparent,
      shape: cardShape,
      child: ListTile(
        contentPadding: contentPadding ??
            const EdgeInsets.symmetric(
              horizontal: AppTokens.s4,
              vertical: AppTokens.s2,
            ),
        leading: icon != null
            ? Icon(
                icon,
                size: iconSize ?? AppTokens.iconLg,
                color: hasError
                    ? theme.colorScheme.error
                    : AppColorsNew.foregroundLight,
              )
            : null,
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: hasError
                ? theme.colorScheme.error
                : AppColorsNew.foreground,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: subtitleColor ?? AppColorsNew.foregroundLight,
                ),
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
            padding: EdgeInsets.only(
              left: AppTokens.s4,
              right: AppTokens.s4,
              top: AppTokens.s1,
            ),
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
