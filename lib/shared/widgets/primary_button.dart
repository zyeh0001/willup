import 'package:flutter/material.dart';

enum PrimaryButtonVariant { filled, outlined }

enum PrimaryButtonSize { regular, compact }

/// Shared button used across forms/modals with consistent typography
/// while allowing variant/size tweaks per screen.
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
    final double verticalPadding =
        size == PrimaryButtonSize.compact ? 12 : 16;
    final TextStyle textStyle = TextStyle(
      fontSize: size == PrimaryButtonSize.compact ? 16 : 18,
      fontWeight: FontWeight.bold,
    );
    final BorderRadius borderRadius = BorderRadius.circular(8);
    final Color spinnerColor = variant == PrimaryButtonVariant.filled
        ? Theme.of(context).colorScheme.onPrimary
        : Theme.of(context).colorScheme.primary;
    final Widget child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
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
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            textStyle: textStyle,
            shape: RoundedRectangleBorder(borderRadius: borderRadius),
          ),
          child: child,
        );
        break;
      case PrimaryButtonVariant.outlined:
        final Color color = Theme.of(context).colorScheme.primary;
        button = OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            textStyle: textStyle,
            foregroundColor: color,
            side: BorderSide(color: color, width: 2),
            shape: RoundedRectangleBorder(borderRadius: borderRadius),
          ),
          child: child,
        );
        break;
    }

    if (!fullWidth) {
      return button;
    }

    return SizedBox(
      width: double.infinity,
      child: button,
    );
  }
}
