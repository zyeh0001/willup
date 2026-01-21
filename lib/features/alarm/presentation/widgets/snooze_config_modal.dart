import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/shared/widgets/primary_button.dart';

/// SnoozeConfigModal bottom sheet for configuring snooze settings
/// Allows selection of snooze count and interval duration
class SnoozeConfigModal extends StatefulWidget {
  const SnoozeConfigModal({
    super.key,
    required this.initialConfig,
    this.autoApply = false,
    this.onConfigChanged,
  }) : assert(
         !autoApply || onConfigChanged != null,
         'onConfigChanged must be provided when autoApply is true',
       );

  final SnoozeConfig initialConfig;
  final bool autoApply;
  final ValueChanged<SnoozeConfig>? onConfigChanged;

  @override
  State<SnoozeConfigModal> createState() => _SnoozeConfigModalState();

  /// Show the snooze config modal and return selected SnoozeConfig
  static Future<SnoozeConfig?> show(
    BuildContext context, {
    required SnoozeConfig initialConfig,
    bool autoApply = false,
    ValueChanged<SnoozeConfig>? onConfigChanged,
  }) {
    assert(
      !autoApply || onConfigChanged != null,
      'onConfigChanged must be provided when autoApply is true',
    );

    return showModalBottomSheet<SnoozeConfig>(
      context: context,
      showDragHandle: true,
      builder: (context) => SnoozeConfigModal(
        initialConfig: initialConfig,
        autoApply: autoApply,
        onConfigChanged: onConfigChanged,
      ),
    );
  }
}

class _SnoozeConfigModalState extends State<SnoozeConfigModal> {
  late int _maxCount;
  late int _intervalMinutes;

  static const List<int> _availableIntervals = [1, 5, 10, 15, 30];

  @override
  void initState() {
    super.initState();
    _maxCount = widget.initialConfig.maxCount;
    _intervalMinutes = widget.initialConfig.intervalMinutes;
  }

  void _notifyAutoApply() {
    if (!widget.autoApply) return;
    final config = SnoozeConfig(
      enabled: widget.initialConfig.enabled,
      intervalMinutes: _intervalMinutes,
      maxCount: _maxCount,
    );
    widget.onConfigChanged?.call(config);
  }

  void _updateMaxCount(int count) {
    setState(() {
      _maxCount = count;
    });
    _notifyAutoApply();
  }

  void _updateInterval(int minutes) {
    setState(() {
      _intervalMinutes = minutes;
    });
    _notifyAutoApply();
  }

  void _onSave() {
    if (widget.autoApply) return;
    final config = SnoozeConfig(
      enabled: true, // Always enabled since modal only shows when snooze is on
      intervalMinutes: _intervalMinutes,
      maxCount: _maxCount,
    );
    Navigator.of(context).pop(config);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title
            Text(
              'Snooze Settings',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.s6),
            // Max count selector
            Text('Snooze Count', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppTokens.s2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(5, (index) {
                final count = index + 1;
                final isSelected = _maxCount == count;

                return GestureDetector(
                  onTap: () {
                    _updateMaxCount(count);
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.dividerColor,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        count.toString(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: AppTokens.s4),
            // Interval selector
            Text('Snooze Duration', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppTokens.s2),
            DropdownButtonFormField<int>(
              key: ValueKey(_intervalMinutes),
              initialValue: _intervalMinutes,
              items: _availableIntervals
                  .map(
                    (interval) => DropdownMenuItem<int>(
                      value: interval,
                      child: Text(
                        interval == 1 ? '1 minute' : '$interval minutes',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _updateInterval(value);
                }
              },
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: AppTokens.s4),
            if (!widget.autoApply)
              PrimaryButton(label: 'Save', onPressed: _onSave),
          ],
        ),
      ),
    );
  }
}
