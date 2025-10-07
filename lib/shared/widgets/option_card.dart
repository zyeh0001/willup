import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/settings_card.dart';

/// Reusable toggleable option card with icon, title, subtitle, and switch.
/// Used by alarm settings (sound, vibration, snooze) and mode settings
/// (app blocking, white noise).
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTap; // Optional: for additional settings

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Switch(value: value, onChanged: onChanged),
        onTap: onTap,
      ),
    );
  }
}
