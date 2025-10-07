import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/name_field.dart';

/// Alarm name input section.
/// Provides text field for entering alarm name with clear icon.
class NameSection extends StatelessWidget {
  const NameSection({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return NameField(
      controller: controller,
      hintText: 'Please fill in the alarm name',
      suffixIcon: const Icon(Icons.clear),
      border: const OutlineInputBorder(),
    );
  }
}
