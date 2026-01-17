import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/shared/widgets/primary_button.dart';

/// Fixed save button at bottom of screen with border separator (no shadow)
/// Used in create/edit screens (alarm, mode, etc.)
///
/// Uses design tokens for consistent styling:
/// - Border instead of shadow for separation
/// - Token-based padding
class FixedSaveButton extends StatelessWidget {
  const FixedSaveButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label = 'Save',
  });

  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final double keyboardInset = mediaQuery.viewInsets.bottom;
    final bool keyboardVisible = keyboardInset > 0;

    return SafeArea(
      top: false,
      minimum: EdgeInsets.all(AppTokens.s3),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardVisible ? keyboardInset : 0),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColorsNew.bg,
            // Use border instead of shadow per design system
            border: Border(
              top: BorderSide(
                color: AppColorsNew.borderDefault,
                width: AppTokens.borderWidth,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.s3),
            child: SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: label,
                onPressed: onPressed,
                isLoading: isLoading,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
