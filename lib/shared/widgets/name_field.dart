import 'package:flutter/material.dart';

/// Shared text field used for naming alarms, modes, and other entities.
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    this.labelText,
    this.hintText,
    this.suffixIcon,
    this.onSuffixIconTap,
    this.border,
    this.errorText,
    this.onChanged,
    this.onTap,
    this.selectAllOnTap = true,
    this.textCapitalization = TextCapitalization.sentences,
  });

  final TextEditingController controller;
  final String? labelText;
  final String? hintText;
  final Widget? suffixIcon;
  final VoidCallback? onSuffixIconTap;
  final InputBorder? border;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool selectAllOnTap;
  final TextCapitalization textCapitalization;

  void _handleTap() {
    if (selectAllOnTap) {
      controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: controller.text.length,
      );
    }
    onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;

    return TextField(
      controller: controller,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        border: border,
        errorText: errorText,
        errorBorder: errorText != null
            ? OutlineInputBorder(
                borderSide: BorderSide(color: errorColor, width: 2),
              )
            : null,
        focusedErrorBorder: errorText != null
            ? OutlineInputBorder(
                borderSide: BorderSide(color: errorColor, width: 2),
              )
            : null,
        suffixIcon: suffixIcon != null && onSuffixIconTap != null
            ? IconButton(
                icon: suffixIcon!,
                onPressed: onSuffixIconTap,
              )
            : suffixIcon,
      ),
      onChanged: onChanged,
      onTap: _handleTap,
    );
  }
}
