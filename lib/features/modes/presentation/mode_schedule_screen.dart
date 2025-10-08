import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/shared/widgets/day_selector.dart';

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
  late DateTime _time;

  @override
  void initState() {
    super.initState();
    final initialDays = widget.args.schedule.daily
        ? List<int>.generate(7, (index) => index)
        : List<int>.from(widget.args.schedule.days);
    initialDays.sort();
    _days = initialDays;
    _daily = widget.args.schedule.daily || _days.length == 7;
    final hour24 = widget.args.schedule.time.hour24;
    _time = DateTime(2020, 1, 1, hour24, widget.args.schedule.time.minute);
  }

  ModeSchedule _buildSchedule() {
    final hour = _time.hour;
    final isAm = hour < 12;
    var hour12 = hour % 12;
    if (hour12 == 0) {
      hour12 = 12;
    }
    final isDaily = _daily || _days.length == 7;
    return widget.args.schedule.copyWith(
      daily: isDaily,
      days: isDaily
          ? List<int>.generate(7, (index) => index)
          : List<int>.from(_days),
      time: widget.args.schedule.time.copyWith(
        hour: hour12,
        minute: _time.minute,
        isAm: isAm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mode Schedule')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Time', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: CupertinoTheme(
                  data: CupertinoTheme.of(context).copyWith(
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: theme.textTheme.headlineSmall,
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    use24hFormat: false,
                    initialDateTime: _time,
                    onDateTimeChanged: (value) {
                      setState(() {
                        _time = value;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
              DaySelector(
                initialSelectedDays: _days.toSet(),
                dailyLabel: 'Repeat Daily',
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
              const Spacer(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: () {
              Navigator.of(context).pop(_buildSchedule());
            },
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Save'),
          ),
        ),
      ),
    );
  }
}
