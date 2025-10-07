import 'package:flutter/material.dart';

/// Shared text field used for naming alarms, modes, and other entities.
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    this.labelText,
    this.hintText,
    this.suffixIcon,
    this.border,
    this.onChanged,
    this.onTap,
    this.selectAllOnTap = true,
    this.textCapitalization = TextCapitalization.sentences,
  });

  final TextEditingController controller;
  final String? labelText;
  final String? hintText;
  final Widget? suffixIcon;
  final InputBorder? border;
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
    return TextField(
      controller: controller,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        border: border,
        suffixIcon: suffixIcon,
      ),
      onChanged: onChanged,
      onTap: _handleTap,
    );
  }
}
