import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/primary_button.dart';

/// Save button section for alarm setup.
/// Fixed at bottom with alarm scheduling logic.
class SaveSection extends StatelessWidget {
  const SaveSection({super.key, required this.onSave});

  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: PrimaryButton(label: 'Save', onPressed: onSave),
    );
  }
}
