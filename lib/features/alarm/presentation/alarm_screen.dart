import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/core/services/alarm_scheduler_service.dart';
import 'package:willup/features/alarm/presentation/widgets/time_section.dart';
import 'package:willup/features/alarm/presentation/widgets/day_section.dart';
import 'package:willup/features/alarm/presentation/widgets/name_section.dart';
import 'package:willup/features/alarm/presentation/widgets/mission_section.dart';
import 'package:willup/features/alarm/presentation/widgets/options_section.dart';
import 'package:willup/features/alarm/presentation/widgets/save_section.dart';

class AlarmScreen extends StatefulWidget {
  const AlarmScreen({super.key});

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  int _selectedHour = DateTime.now().hour % 12 == 0
      ? 12
      : DateTime.now().hour % 12;
  int _selectedMinute = DateTime.now().minute;
  bool _isAM = DateTime.now().hour < 12;

  Set<int> _selectedDays = {}; // 0 = Sunday, 6 = Saturday

  final TextEditingController _alarmNameController = TextEditingController();

  final List<String> _missions = ['Shake phone 50 times'];

  bool _alarmSoundEnabled = true;
  bool _vibrationEnabled = true;
  bool _snoozeEnabled = false;

  @override
  void dispose() {
    _alarmNameController.dispose();
    super.dispose();
  }

  Future<void> _scheduleAlarm() async {
    final now = DateTime.now();
    int hour24 = _isAM
        ? (_selectedHour == 12 ? 0 : _selectedHour)
        : (_selectedHour == 12 ? 12 : _selectedHour + 12);

    var scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      hour24,
      _selectedMinute,
    );

    // If the time is in the past, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    try {
      // Schedule alarm using native Android AlarmManager
      await AlarmSchedulerService.scheduleAlarm(id: 0, dateTime: scheduledDate);

      if (mounted) {
        final timeString =
            '${_selectedHour.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')} ${_isAM ? 'AM' : 'PM'}';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Alarm set for $timeString')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Failed to set alarm. Please check alarm permissions in settings.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Set Alarm'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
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
                  TimeSection(
                    selectedHour: _selectedHour,
                    selectedMinute: _selectedMinute,
                    isAM: _isAM,
                    onTimeChanged: (hour, minute, isAM) {
                      setState(() {
                        _selectedHour = hour;
                        _selectedMinute = minute;
                        _isAM = isAM;
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Day Selector
                  DaySection(
                    selectedDays: _selectedDays,
                    onDaysChanged: (days) {
                      setState(() {
                        _selectedDays = days;
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Alarm Name Input
                  NameSection(controller: _alarmNameController),
                  const SizedBox(height: 24),

                  // Wake-up Missions
                  MissionSection(
                    missions: _missions,
                    onMissionRemoved: (mission) {
                      setState(() {
                        _missions.remove(mission);
                      });
                    },
                    onAddMissionPressed: () {
                      // TODO: Open mission selection modal
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Mission selection coming soon'),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Alarm Options
                  OptionsSection(
                    alarmSoundEnabled: _alarmSoundEnabled,
                    vibrationEnabled: _vibrationEnabled,
                    snoozeEnabled: _snoozeEnabled,
                    onAlarmSoundChanged: (value) {
                      setState(() {
                        _alarmSoundEnabled = value;
                      });
                    },
                    onVibrationChanged: (value) {
                      setState(() {
                        _vibrationEnabled = value;
                      });
                    },
                    onSnoozeChanged: (value) {
                      setState(() {
                        _snoozeEnabled = value;
                      });
                    },
                    onSoundSettingsTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Sound picker coming soon'),
                        ),
                      );
                    },
                    onVibrationSettingsTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Vibration settings coming soon'),
                        ),
                      );
                    },
                    onSnoozeSettingsTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Snooze settings coming soon'),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 80), // Space for fixed button
                ],
              ),
            ),
          ),

          // Save Button (Fixed at bottom)
          SaveSection(onSave: _scheduleAlarm),
        ],
      ),
    );
  }
}
