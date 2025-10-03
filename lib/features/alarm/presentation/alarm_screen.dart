import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/core/services/alarm_scheduler_service.dart';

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

  bool _isDailySelected = false;
  Set<int> _selectedDays = {}; // 0 = Sunday, 6 = Saturday

  final TextEditingController _alarmNameController = TextEditingController();

  List<String> _missions = ['Shake phone 50 times'];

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
                  // Step 2 – Time Selector
                  _buildTimeSelector(),
                  const SizedBox(height: 24),

                  // Step 3 – Daily & Weekday Selector
                  _buildDaySelector(),
                  const SizedBox(height: 24),

                  // Step 4 – Alarm Name Input
                  _buildAlarmNameInput(),
                  const SizedBox(height: 24),

                  // Step 5 – Wake-up Missions
                  _buildWakeupMissions(),
                  const SizedBox(height: 24),

                  // Step 6 – Alarm Options
                  _buildAlarmOptions(),
                  const SizedBox(height: 80), // Space for fixed button
                ],
              ),
            ),
          ),

          // Step 7 – Save Button (Fixed at bottom)
          _buildSaveButton(),
        ],
      ),
    );
  }

  Widget _buildTimeSelector() {
    return SizedBox(
      height: 200,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Hour Picker
          SizedBox(
            width: 80,
            child: ListWheelScrollView.useDelegate(
              itemExtent: 50,
              diameterRatio: 1.5,
              physics: const FixedExtentScrollPhysics(),
              controller: FixedExtentScrollController(
                initialItem: _selectedHour - 1,
              ),
              onSelectedItemChanged: (index) {
                setState(() {
                  _selectedHour = index + 1;
                });
              },
              childDelegate: ListWheelChildBuilderDelegate(
                builder: (context, index) {
                  final hour = (index % 12) + 1;
                  final isSelected = hour == _selectedHour;
                  return Center(
                    child: Text(
                      hour.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: isSelected ? 32 : 24,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.4),
                      ),
                    ),
                  );
                },
                childCount: 120, // Infinite scroll
              ),
            ),
          ),

          const Text(
            ':',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),

          // Minute Picker
          SizedBox(
            width: 80,
            child: ListWheelScrollView.useDelegate(
              itemExtent: 50,
              diameterRatio: 1.5,
              physics: const FixedExtentScrollPhysics(),
              controller: FixedExtentScrollController(
                initialItem: _selectedMinute,
              ),
              onSelectedItemChanged: (index) {
                setState(() {
                  _selectedMinute = index % 60;
                });
              },
              childDelegate: ListWheelChildBuilderDelegate(
                builder: (context, index) {
                  final minute = index % 60;
                  final isSelected = minute == _selectedMinute;
                  return Center(
                    child: Text(
                      minute.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: isSelected ? 32 : 24,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.4),
                      ),
                    ),
                  );
                },
                childCount: 600, // Infinite scroll
              ),
            ),
          ),

          const SizedBox(width: 16),

          // AM/PM Toggle
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAmPmButton('AM', _isAM),
              const SizedBox(height: 8),
              _buildAmPmButton('PM', !_isAM),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmPmButton(String label, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isAM = label == 'AM';
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.black
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildDaySelector() {
    final days = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: const Text('Daily'),
          value: _isDailySelected,
          onChanged: (value) {
            setState(() {
              _isDailySelected = value ?? false;
              if (_isDailySelected) {
                _selectedDays = {0, 1, 2, 3, 4, 5, 6};
              } else {
                _selectedDays.clear();
              }
            });
          },
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(7, (index) {
            final isSelected = _selectedDays.contains(index);
            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedDays.remove(index);
                    _isDailySelected = false;
                  } else {
                    _selectedDays.add(index);
                    if (_selectedDays.length == 7) {
                      _isDailySelected = true;
                    }
                  }
                });
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    days[index],
                    style: TextStyle(
                      color: isSelected
                          ? Colors.black
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildAlarmNameInput() {
    return TextField(
      controller: _alarmNameController,
      decoration: const InputDecoration(
        hintText: 'Please fill in the alarm name',
        border: OutlineInputBorder(),
        suffixIcon: Icon(Icons.clear),
      ),
      onTap: () {
        // Select all text when tapped
        _alarmNameController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _alarmNameController.text.length,
        );
      },
    );
  }

  Widget _buildWakeupMissions() {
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
        ..._missions.map(
          (mission) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.vibration),
              title: Text(mission),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _missions.remove(mission);
                  });
                },
              ),
            ),
          ),
        ),
        if (_missions.length < 3)
          OutlinedButton.icon(
            onPressed: () {
              // TODO: Open mission selection modal
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Mission selection coming soon')),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Mission'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
      ],
    );
  }

  Widget _buildAlarmOptions() {
    return Column(
      children: [
        _buildOptionCard(
          title: 'Alarm Sound',
          subtitle: 'Default ringtone',
          icon: Icons.music_note,
          value: _alarmSoundEnabled,
          onChanged: (value) {
            setState(() {
              _alarmSoundEnabled = value;
            });
          },
          onTap: () {
            // TODO: Open sound picker
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sound picker coming soon')),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildOptionCard(
          title: 'Vibration',
          subtitle: 'Basic vibration pattern',
          icon: Icons.vibration,
          value: _vibrationEnabled,
          onChanged: (value) {
            setState(() {
              _vibrationEnabled = value;
            });
          },
          onTap: () {
            // TODO: Open vibration settings
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Vibration settings coming soon')),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildOptionCard(
          title: 'Snooze',
          subtitle: '5 min, 3 times',
          icon: Icons.snooze,
          value: _snoozeEnabled,
          onChanged: (value) {
            setState(() {
              _snoozeEnabled = value;
            });
          },
          onTap: () {
            // TODO: Open snooze settings
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Snooze settings coming soon')),
            );
          },
        ),
      ],
    );
  }

  Widget _buildOptionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Switch(value: value, onChanged: onChanged),
        onTap: onTap,
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _scheduleAlarm,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          child: const Text('Save'),
        ),
      ),
    );
  }
}
