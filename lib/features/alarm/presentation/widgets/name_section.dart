import 'package:flutter/material.dart';

/// Alarm name input section.
/// Provides text field for entering alarm name with clear icon.
class NameSection extends StatelessWidget {
  const NameSection({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: const InputDecoration(
        hintText: 'Please fill in the alarm name',
        border: OutlineInputBorder(),
        suffixIcon: Icon(Icons.clear),
      ),
      onTap: () {
        // Select all text when tapped
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      },
    );
  }
}
