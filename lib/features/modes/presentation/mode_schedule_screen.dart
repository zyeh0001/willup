import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/shared/widgets/day_selector.dart';
import 'package:willup/shared/widgets/time_picker.dart';
import 'package:willup/shared/widgets/primary_button.dart';

class ModeScheduleScreenArgs {
  const ModeScheduleScreenArgs({required this.schedule});

  final ModeSchedule schedule;
}

class ModeScheduleScreen extends StatefulWidget {
  const ModeScheduleScreen({super.key, required this.args});

  final ModeScheduleScreenArgs args;

  @override
  State<ModeScheduleScreen> createState() => _ModeScheduleScreenState();
}

class _ModeScheduleScreenState extends State<ModeScheduleScreen> {
  late bool _daily;
  late List<int> _days;
  late int _selectedHour; // 1-12
  late int _selectedMinute; // 0-59
  late bool _isAM;

  @override
  void initState() {
    super.initState();
    final initialDays = widget.args.schedule.daily
        ? List<int>.generate(7, (index) => index)
        : List<int>.from(widget.args.schedule.days);
    initialDays.sort();
    _days = initialDays;
    _daily = widget.args.schedule.daily || _days.length == 7;

    // Initialize time from ModeTimeOfDay
    _selectedHour = widget.args.schedule.time.hour;
    _selectedMinute = widget.args.schedule.time.minute;
    _isAM = widget.args.schedule.time.isAm;
  }

  ModeSchedule _buildSchedule() {
    final isDaily = _daily || _days.length == 7;
    return widget.args.schedule.copyWith(
      daily: isDaily,
      days: isDaily
          ? List<int>.generate(7, (index) => index)
          : List<int>.from(_days),
      time: widget.args.schedule.time.copyWith(
        hour: _selectedHour,
        minute: _selectedMinute,
        isAm: _isAM,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mode Schedule')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Time', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppTokens.s3),
              TimePicker(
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
              ),
              const SizedBox(height: AppTokens.s6),
              DaySelector(
                initialSelectedDays: _days.toSet(),
                dailyLabel: 'Daily',
                dailyDescription: const Text(
                  'Apply this schedule every day of the week',
                ),
                minSelectedDays: 0,
                onDaysChanged: (selection) {
                  setState(() {
                    _days = selection.toList()..sort();
                    _daily = _days.length == 7;
                  });
                },
              ),
              const SizedBox(height: AppTokens.s6),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton(
            label: 'Save',
            onPressed: () {
              context.pop(_buildSchedule());
            },
          ),
        ),
      ),
    );
  }
}
