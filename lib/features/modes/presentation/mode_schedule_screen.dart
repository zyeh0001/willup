import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:willup/features/modes/domain/mode.dart';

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
  static const _daysLabels = <String>[
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  late bool _daily;
  late List<int> _days;
  late DateTime _time;

  @override
  void initState() {
    super.initState();
    _daily = widget.args.schedule.daily;
    _days = List<int>.from(widget.args.schedule.days);
    final hour24 = widget.args.schedule.time.hour24;
    _time = DateTime(2020, 1, 1, hour24, widget.args.schedule.time.minute);

    if (_days.isEmpty) {
      final now = DateTime.now();
      _days = <int>[now.weekday % 7];
    }
  }

  void _toggleDay(int index) {
    setState(() {
      if (_days.contains(index)) {
        if (_days.length > 1) {
          _days.remove(index);
        }
      } else {
        _days.add(index);
      }
      _days.sort();
      _daily = _days.length == 7;
    });
  }

  ModeSchedule _buildSchedule() {
    final hour = _time.hour;
    final isAm = hour < 12;
    var hour12 = hour % 12;
    if (hour12 == 0) {
      hour12 = 12;
    }
    return widget.args.schedule.copyWith(
      daily: _daily,
      days: _daily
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
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Repeat Daily'),
                subtitle: const Text(
                  'Apply this schedule every day of the week',
                ),
                value: _daily,
                onChanged: (value) {
                  setState(() {
                    _daily = value ?? false;
                    if (_daily) {
                      _days = List<int>.generate(7, (index) => index);
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              _DaySelector(
                days: _days,
                daily: _daily,
                labels: _daysLabels,
                onDayTapped: _toggleDay,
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

class _DaySelector extends StatelessWidget {
  const _DaySelector({
    required this.days,
    required this.daily,
    required this.labels,
    required this.onDayTapped,
  });

  final List<int> days;
  final bool daily;
  final List<String> labels;
  final ValueChanged<int> onDayTapped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedSet = days.toSet();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(labels.length, (index) {
        final selected = selectedSet.contains(index);
        final background = selected
            ? theme.colorScheme.primary
            : theme.colorScheme.surfaceContainerHighest;
        final foreground = selected
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onSurfaceVariant;
        return GestureDetector(
          onTap: () => onDayTapped(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: daily && selectedSet.length == 7
                  ? theme.colorScheme.primary
                  : background,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                labels[index],
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: daily && selectedSet.length == 7
                      ? theme.colorScheme.onPrimary
                      : foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
