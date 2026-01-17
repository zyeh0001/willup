import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

enum PrimaryButtonVariant { filled, outlined }

enum PrimaryButtonSize { regular, compact }

/// Shared button used across forms/modals with consistent typography
/// while allowing variant/size tweaks per screen.
///
/// Uses design tokens for consistent styling:
/// - Regular: 14px vertical padding, 16px font
/// - Compact: 12px vertical padding, 14px font
/// - 8px border radius
/// - 0 elevation (flat design)
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.variant = PrimaryButtonVariant.filled,
    this.size = PrimaryButtonSize.regular,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final PrimaryButtonVariant variant;
  final PrimaryButtonSize size;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Use token-based sizing
    final double verticalPadding = size == PrimaryButtonSize.compact
        ? AppTokens.s3 // 12px
        : 14.0; // Standard button padding
    final TextStyle textStyle = TextStyle(
      fontSize: size == PrimaryButtonSize.compact
          ? AppTokens.fontBase // 14px
          : AppTokens.fontLg, // 16px
      fontWeight: FontWeight.w500, // Use w500 per design system
    );

    final Color spinnerColor = variant == PrimaryButtonVariant.filled
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.primary;

    final Widget child = isLoading
        ? SizedBox(
            height: AppTokens.iconMd,
            width: AppTokens.iconMd,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
            ),
          )
        : Text(label);

    late final Widget button;
    switch (variant) {
      case PrimaryButtonVariant.filled:
        button = FilledButton(
          onPressed: isLoading ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            disabledBackgroundColor: AppColorsNew.surface200,
            disabledForegroundColor: AppColorsNew.foregroundMuted,
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            elevation: 0, // No elevation per design system
            textStyle: textStyle,
            shape: RoundedRectangleBorder(
              borderRadius: AppTokens.radiusButton,
            ),
          ),
          child: child,
        );
        break;
      case PrimaryButtonVariant.outlined:
        button = OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            textStyle: textStyle,
            foregroundColor: AppColorsNew.foreground,
            disabledForegroundColor: AppColorsNew.foregroundMuted,
            side: BorderSide(
              color: AppColorsNew.borderStrong,
              width: AppTokens.borderWidth,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: AppTokens.radiusButton,
            ),
          ),
          child: child,
        );
        break;
    }

    if (!fullWidth) {
      return button;
    }

    return SizedBox(width: double.infinity, child: button);
  }
}
