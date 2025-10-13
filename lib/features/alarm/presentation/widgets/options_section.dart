import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/option_card.dart';

/// Alarm options section (sound, vibration, snooze).
/// Uses OptionCard shared widget for each toggleable option.
class OptionsSection extends StatelessWidget {
  const OptionsSection({
    super.key,
    required this.alarmSoundEnabled,
    required this.vibrationEnabled,
    required this.snoozeEnabled,
    required this.onAlarmSoundChanged,
    required this.onVibrationChanged,
    required this.onSnoozeChanged,
    required this.onSoundSettingsTap,
    required this.onVibrationSettingsTap,
    required this.onSnoozeSettingsTap,
  });

  final bool alarmSoundEnabled;
  final bool vibrationEnabled;
  final bool snoozeEnabled;
  final ValueChanged<bool> onAlarmSoundChanged;
  final ValueChanged<bool> onVibrationChanged;
  final ValueChanged<bool> onSnoozeChanged;
  final VoidCallback onSoundSettingsTap;
  final VoidCallback onVibrationSettingsTap;
  final VoidCallback onSnoozeSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        OptionCard(
          title: 'Alarm Sound',
          subtitle: 'Default ringtone',
          icon: Icons.music_note,
          trailing: Switch(
            value: alarmSoundEnabled,
            onChanged: onAlarmSoundChanged,
          ),
          onTap: onSoundSettingsTap,
        ),
        const SizedBox(height: 12),
        OptionCard(
          title: 'Vibration',
          subtitle: 'Basic vibration pattern',
          icon: Icons.vibration,
          trailing: Switch(
            value: vibrationEnabled,
            onChanged: onVibrationChanged,
          ),
          onTap: onVibrationSettingsTap,
        ),
        const SizedBox(height: 12),
        OptionCard(
          title: 'Snooze',
          subtitle: '5 min, 3 times',
          icon: Icons.snooze,
          trailing: Switch(value: snoozeEnabled, onChanged: onSnoozeChanged),
          onTap: onSnoozeSettingsTap,
        ),
      ],
    );
  }
}
