import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/primary_button.dart';

/// Fixed save button at bottom of screen with shadow and full width
/// Used in create/edit screens (alarm, mode, etc.)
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
      minimum: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardVisible ? keyboardInset : 0),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).shadowColor.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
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
