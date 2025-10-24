import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/system_ringtone_service.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/widgets/mission_chip.dart';
import 'package:willup/features/alarm/presentation/widgets/snooze_config_modal.dart';
import 'package:willup/features/alarm/presentation/widgets/sound_picker_modal.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/shared/widgets/time_picker.dart';
import 'package:willup/shared/widgets/day_selector.dart';
import 'package:willup/shared/widgets/option_card.dart';
import 'package:willup/shared/widgets/fixed_save_button.dart';

/// CreateEditAlarmScreen for creating or editing alarms
/// - alarm == null: Create mode with default values
/// - alarm != null: Edit mode with pre-filled values
class CreateEditAlarmScreen extends ConsumerStatefulWidget {
  const CreateEditAlarmScreen({super.key, this.alarm});

  final Alarm? alarm;

  @override
  ConsumerState<CreateEditAlarmScreen> createState() =>
      _CreateEditAlarmScreenState();
}

class _CreateEditAlarmScreenState extends ConsumerState<CreateEditAlarmScreen> {
  late int _selectedHour; // 1-12
  late int _selectedMinute; // 0-59
  late bool _isAM;
  late Set<int> _selectedDays;
  late String _label;
  late AlarmSound _sound;
  late SnoozeConfig _snoozeConfig;
  late bool _vibrationEnabled;
  late bool _volumeRampEnabled;
  final List<Map<String, dynamic>> _selectedMissions = [];

  final _labelController = TextEditingController();
  List<SystemAlarmTone>? _systemAlarmTones;

  @override
  void initState() {
    super.initState();
    _loadSystemAlarmTones();

    // Initialize with existing alarm or defaults
    if (widget.alarm != null) {
      final alarm = widget.alarm!;
      final hour24 = alarm.timeLocal.hour;
      _isAM = hour24 < 12;
      _selectedHour = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
      _selectedMinute = alarm.timeLocal.minute;

      _selectedDays = alarm.recurrence.when(
        oneTime: (_) => <int>{},
        weekly: (days) => days,
      );
      _label = alarm.label;
      _labelController.text = _label;
      _sound = alarm.sound;
      _snoozeConfig = alarm.snooze;
      _vibrationEnabled = alarm.vibration.enabled;
      _volumeRampEnabled = alarm.volumeRamp.enabled;
    } else {
      // Defaults for new alarm - default to 8:00 AM
      _selectedHour = 8;
      _selectedMinute = 0;
      _isAM = true;

      _selectedDays = <int>{};
      _label = '';
      _sound = const AlarmSound.systemRingtone(
        ringtoneId: 'default',
        loop: true,
      );
      _snoozeConfig = const SnoozeConfig(
        enabled: false,
        intervalMinutes: 5,
        maxCount: 3,
      );
      _vibrationEnabled = true;
      _volumeRampEnabled = false;
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _loadSystemAlarmTones() async {
    try {
      final tones = await SystemRingtoneService.getSystemAlarmTones();
      if (mounted) {
        setState(() {
          _systemAlarmTones = tones;
        });
      }
    } catch (e) {
      // Ignore errors, will show default name
    }
  }

  Future<void> _selectSound() async {
    final result = await SoundPickerModal.show(context, initialSound: _sound);

    if (result != null) {
      setState(() {
        _sound = result.sound;
      });
    }
  }

  Future<void> _configureSnooze() async {
    final result = await SnoozeConfigModal.show(
      context,
      initialConfig: _snoozeConfig,
    );

    if (result != null) {
      setState(() {
        _snoozeConfig = result;
      });
    }
  }

  Future<void> _addMission() async {
    final result = await context.push<Map<String, dynamic>>(
      '/missions?selection=true',
    );

    if (result != null) {
      setState(() {
        _selectedMissions.add(result);
      });
    }
  }

  String _getSoundDisplayName() {
    return _sound.when(
      systemRingtone: (id, _) {
        // Look up the ringtone title from the loaded system tones
        if (_systemAlarmTones != null) {
          final tone = _systemAlarmTones!.firstWhere(
            (tone) => tone.uri == id,
            orElse: () =>
                const SystemAlarmTone(title: 'System ringtone', uri: ''),
          );
          return tone.title;
        }
        return 'System ringtone';
      },
      appAsset: (path, _) {
        // Look up the app asset sound title
        final allAssetSounds = [
          ...AppAssetSoundService.getAlarmSounds(),
          ...AppAssetSoundService.getWhiteNoiseSounds(),
        ];

        final sound = allAssetSounds.firstWhere(
          (sound) => sound.assetPath == path,
          orElse: () => const AppAssetSound(assetPath: '', title: 'App Sound'),
        );
        return sound.title;
      },
      fileUri: (uri, _) => uri.split('/').last,
    );
  }

  bool _validate() {
    // Alarm name is optional, no validation needed
    return true;
  }

  Future<void> _save() async {
    if (!_validate()) {
      return;
    }

    // Convert to 24-hour format
    final hour24 = _isAM
        ? (_selectedHour == 12 ? 0 : _selectedHour)
        : (_selectedHour == 12 ? 12 : _selectedHour + 12);

    // Debug: Print sound before saving
    print('🎵 CreateEditAlarm: Saving alarm with sound: $_sound');
    print('🎵 CreateEditAlarm: Sound type: ${_sound.runtimeType}');

    final alarm = Alarm(
      id: widget.alarm?.id ?? const Uuid().v4(),
      label: _label.trim(),
      timeLocal: TimeLocal(hour: hour24, minute: _selectedMinute),
      timezone: tz.local.name,
      recurrence: _selectedDays.isEmpty
          ? RecurrenceRule.oneTime(dateLocal: DateTime.now())
          : RecurrenceRule.weekly(days: _selectedDays),
      enabled: true, // Always enable alarm when saving
      snooze: _snoozeConfig,
      volumeRamp: VolumeRamp(
        enabled: _volumeRampEnabled,
        startVolume: 0.3,
        maxVolume: 1.0,
        durationSeconds: 30,
      ),
      vibration: VibrationConfig(
        enabled: _vibrationEnabled,
        patternMs: const [0, 500, 200, 500],
        intensity: 0.8,
      ),
      sound: _sound,
      missions: widget.alarm?.missions ?? [],
      createdAt: widget.alarm?.createdAt,
      updatedAt: DateTime.now(),
    );

    try {
      await ref.read(alarmsProvider.notifier).upsert(alarm);

      if (!mounted) return;

      // Calculate time until alarm and show appropriate message
      final now = DateTime.now();
      // Create alarm time in local timezone (using regular DateTime)
      final alarmTime = DateTime(
        now.year,
        now.month,
        now.day,
        hour24,
        _selectedMinute,
      );

      // If alarm time has passed today, it's for tomorrow
      final nextAlarmTime = alarmTime.isBefore(now)
          ? alarmTime.add(const Duration(days: 1))
          : alarmTime;

      final difference = nextAlarmTime.difference(now);
      final hours = difference.inHours;
      final minutes = difference.inMinutes;

      final String message;
      if (minutes < 1) {
        message = 'Alarm set to ring in less than a minute';
      } else if (hours >= 1) {
        message =
            'Alarm set for $hours ${hours == 1 ? 'hour' : 'hours'} from now';
      } else {
        message =
            'Alarm set for $minutes ${minutes == 1 ? 'minute' : 'minutes'} from now';
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error saving alarm: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.alarm == null ? 'Set Alarm' : 'Edit Alarm'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Time Selector
                  _buildTimeSelector(),
                  const SizedBox(height: 24),

                  // Day Selector
                  _buildDaySelector(),
                  const SizedBox(height: 24),

                  // Alarm Name Input
                  _buildAlarmNameInput(),
                  const SizedBox(height: 24),

                  // Wake-up Missions
                  _buildWakeupMissions(),
                  const SizedBox(height: 24),

                  // Alarm Options
                  _buildAlarmOptions(),
                  const SizedBox(height: 80), // Space for fixed button
                ],
              ),
            ),
          ),

          // Save Button (Fixed at bottom)
          FixedSaveButton(onPressed: _save),
        ],
      ),
    );
  }

  Widget _buildTimeSelector() {
    return TimePicker(
      initialHour: _selectedHour,
      initialMinute: _selectedMinute,
      initialIsAM: _isAM,
      onTimeChanged: (timeValue) {
        setState(() {
          _selectedHour = timeValue.hour;
          _selectedMinute = timeValue.minute;
          _isAM = timeValue.isAM;
        });
      },
    );
  }

  Widget _buildDaySelector() {
    return DaySelector(
      initialSelectedDays: _selectedDays,
      onDaysChanged: (days) {
        setState(() {
          _selectedDays = days;
        });
      },
    );
  }

  Widget _buildAlarmNameInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Alarm name',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _labelController,
          decoration: const InputDecoration(
            hintText: 'Alarm name (optional)',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            setState(() {
              _label = value;
            });
          },
          onTap: () {
            // Select all text when tapped
            _labelController.selection = TextSelection(
              baseOffset: 0,
              extentOffset: _labelController.text.length,
            );
          },
        ),
      ],
    );
  }

  Widget _buildWakeupMissions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Wake-up mission',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              '${_selectedMissions.length}/3',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: AppColors.surfaceA60),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Mission chips and add button
        Wrap(
          spacing: 10,
          runSpacing: 12,
          children: [
            // Selected mission chips
            ..._selectedMissions.asMap().entries.map((entry) {
              final index = entry.key;
              final mission = entry.value;
              return _buildMissionChip(mission, index);
            }),
            // Add mission button (only show if less than 3 missions)
            if (_selectedMissions.length < 3) _buildAddMissionButton(),
          ],
        ),
      ],
    );
  }

  Widget _buildMissionChip(Map<String, dynamic> mission, int index) {
    final color = mission['color'] as Color;
    final icon = mission['icon'] as IconData;
    final name = mission['name'] as String? ?? mission['type'] as String;
    final configSummary = mission['configSummary'] as String?;

    return MissionChip(
      color: color,
      icon: icon,
      name: name,
      configSummary: configSummary,
      onRemove: () => _removeMission(index),
    );
  }

  Widget _buildAddMissionButton() {
    return AddMissionButton(onTap: _addMission);
  }

  void _removeMission(int index) {
    setState(() {
      _selectedMissions.removeAt(index);
    });
  }

  Widget _buildAlarmOptions() {
    return Column(
      children: [
        OptionCard(
          title: 'Alarm Sound',
          subtitle: _getSoundDisplayName(),
          icon: Icons.music_note,
          subtitleColor: AppColors.surfaceA60,
          onTap: _selectSound,
        ),
        const SizedBox(height: 12),
        OptionCard(
          title: 'Vibration',
          subtitle: _vibrationEnabled ? 'Enabled' : 'Disabled',
          icon: Icons.vibration,
          subtitleColor: AppColors.surfaceA60,
          trailing: Switch(
            value: _vibrationEnabled,
            onChanged: (value) {
              setState(() {
                _vibrationEnabled = value;
              });
            },
          ),
          onTap: () {
            setState(() {
              _vibrationEnabled = !_vibrationEnabled;
            });
          },
        ),
        const SizedBox(height: 12),
        OptionCard(
          title: 'Snooze',
          subtitle: _snoozeConfig.enabled
              ? '${_snoozeConfig.intervalMinutes} min, ${_snoozeConfig.maxCount} times'
              : 'Disabled',
          icon: Icons.snooze,
          subtitleColor: AppColors.surfaceA60,
          trailing: Switch(
            value: _snoozeConfig.enabled,
            onChanged: (value) {
              setState(() {
                _snoozeConfig = SnoozeConfig(
                  enabled: value,
                  intervalMinutes: _snoozeConfig.intervalMinutes,
                  maxCount: _snoozeConfig.maxCount,
                );
              });
            },
          ),
          onTap: () {
            // Only show config modal if snooze is enabled
            // If disabled, just toggle it on
            if (_snoozeConfig.enabled) {
              _configureSnooze();
            } else {
              setState(() {
                _snoozeConfig = SnoozeConfig(
                  enabled: true,
                  intervalMinutes: _snoozeConfig.intervalMinutes,
                  maxCount: _snoozeConfig.maxCount,
                );
              });
            }
          },
        ),
        const SizedBox(height: 12),
        OptionCard(
          title: 'Extra Loud',
          subtitle: _volumeRampEnabled ? 'Overwrite to max volume' : 'Disabled',
          icon: Icons.volume_up,
          subtitleColor: AppColors.surfaceA60,
          trailing: Switch(
            value: _volumeRampEnabled,
            onChanged: (value) {
              setState(() {
                _volumeRampEnabled = value;
              });
            },
          ),
          onTap: () {
            setState(() {
              _volumeRampEnabled = !_volumeRampEnabled;
            });
          },
        ),
      ],
    );
  }
}
