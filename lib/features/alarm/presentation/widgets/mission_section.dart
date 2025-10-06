import 'package:flutter/material.dart';

/// Wake-up mission section for alarm setup.
/// Displays mission list and provides add/remove functionality.
class MissionSection extends StatelessWidget {
  const MissionSection({
    super.key,
    required this.missions,
    required this.onMissionRemoved,
    required this.onAddMissionPressed,
  });

  final List<String> missions;
  final ValueChanged<String> onMissionRemoved;
  final VoidCallback onAddMissionPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Wake-up mission',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...missions.map(
          (mission) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.vibration),
              title: Text(mission),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => onMissionRemoved(mission),
              ),
            ),
          ),
        ),
        if (missions.length < 3)
          OutlinedButton.icon(
            onPressed: onAddMissionPressed,
            icon: const Icon(Icons.add),
            label: const Text('Add Mission'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
      ],
    );
  }
}
