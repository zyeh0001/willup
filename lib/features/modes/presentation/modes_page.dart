import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/modes/data/app_blocker_store.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/app_blocker/app_blocker_setup_wizard.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';

class ModesPage extends ConsumerStatefulWidget {
  const ModesPage({super.key});

  @override
  ConsumerState<ModesPage> createState() => _ModesPageState();
}

class _ModesPageState extends ConsumerState<ModesPage> {
  final ModesRepository _repository = ModesRepository.instance;
  bool _loading = true;
  String? _quickStartModeId;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _repository.init();
    if (!mounted) {
      return;
    }
    final availableModes = _repository.modes.value;
    setState(() {
      _quickStartModeId ??= availableModes.isNotEmpty
          ? availableModes.first.id
          : null;
      _loading = false;
    });
    await ref.read(modeSessionControllerProvider.notifier).initialize();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowAppBlockerOnboarding();
    });
  }

  IconData _iconForMode(Mode mode) {
    switch (mode.type) {
      case ModeType.preSleep:
        return Icons.nightlight_round;
      case ModeType.focus:
        return Icons.school;
      case ModeType.custom:
        return Icons.tune;
    }
  }

  String _subtitleForMode(Mode mode) {
    final duration = mode.duration;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final parts = <String>[];
    if (hours > 0) {
      final buffer = StringBuffer('${hours}h');
      if (minutes > 0) {
        buffer.write(' ${minutes}m');
      }
      parts.add(buffer.toString());
    } else {
      parts.add('${minutes} min');
    }
    if (mode.whiteNoise) {
      parts.add('White noise');
    }
    return parts.join(' \u2022 ');
  }

  Mode? _selectedQuickStartMode(List<Mode> modes) {
    if (modes.isEmpty) {
      return null;
    }
    if (_quickStartModeId != null) {
      for (final mode in modes) {
        if (mode.id == _quickStartModeId) {
          return mode;
        }
      }
    }
    return modes.first;
  }

  Widget _buildQuickStartSection(
    List<Mode> modes,
    ModeSessionState sessionState,
  ) {
    final theme = Theme.of(context);
    final selectedMode = _selectedQuickStartMode(modes);
    final bool hasSession = sessionState.isActive;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quick Start', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (modes.isEmpty)
              const Text(
                'No modes available yet. Create a mode to get started.',
              )
            else ...[
              DropdownButtonFormField<String>(
                value: selectedMode?.id,
                items: modes
                    .map(
                      (mode) => DropdownMenuItem<String>(
                        value: mode.id,
                        child: Text(mode.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _quickStartModeId = value;
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Choose a mode',
                  border: OutlineInputBorder(),
                ),
              ),
              if (selectedMode != null) ...[
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      child: Icon(_iconForMode(selectedMode), size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedMode.name,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _subtitleForMode(selectedMode),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Builder(
                      builder: (context) {
                        Widget button = FilledButton(
                          onPressed: selectedMode == null || hasSession
                              ? null
                              : () => _startQuickStartMode(selectedMode),
                          child: const Text('Start'),
                        );
                        if (hasSession) {
                          button = Tooltip(
                            message: 'A session is already active',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _showActiveSessionSnack(sessionState),
                              child: AbsorbPointer(child: button),
                            ),
                          );
                        }
                        return button;
                      },
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _startQuickStartMode(Mode mode) async {
    await _startMode(mode);
  }

  void _showActiveSessionSnack(ModeSessionState sessionState) {
    if (!mounted) {
      return;
    }
    final String? activeModeId = sessionState.active?.modeId;
    final Mode? activeMode =
        sessionState.mode ?? (activeModeId != null ? _repository.getById(activeModeId) : null);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('A session is already active.'),
          action: SnackBarAction(
            label: 'View',
            onPressed: () {
              if (!mounted) {
                return;
              }
              context.push(
                '/modes/session',
                extra: ModeSessionRouteArgs(
                  mode: activeMode,
                  modeId: activeModeId,
                  entry: ModeSessionEntry.quickStart,
                ),
              );
            },
          ),
        ),
      );
  }

  Future<void> _maybeShowAppBlockerOnboarding() async {
    if (!mounted) {
      return;
    }
    final bool supported =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (!supported) {
      return;
    }
    final store = AppBlockerStore.instance;
    final bool onboarded = await store.isPermissionsOnboarded();
    if (!mounted) {
      return;
    }
    if (onboarded) {
      return;
    }
    final bool? completed = await showAppBlockerSetupWizard(context);
    if (!mounted) {
      return;
    }
    if (completed == true) {
      await store.setPermissionsOnboarded(true);
    }
  }

  String _scheduleLabel(Mode mode) {
    final schedule = mode.schedule;
    if (!schedule.enabled) {
      return 'Schedule off';
    }
    final timeLabel = schedule.time.format();
    if (schedule.daily) {
      return 'Daily \u2022 $timeLabel';
    }
    if (schedule.days.isEmpty) {
      final now = DateTime.now();
      final todayOccurrence = DateTime(
        now.year,
        now.month,
        now.day,
        schedule.time.hour24,
        schedule.time.minute,
      );
      final dayLabel = todayOccurrence.isBefore(now) ? 'Tomorrow' : 'Today';
      return '$dayLabel \u2022 $timeLabel';
    }
    final sortedDays = List<int>.from(schedule.days)..sort();
    final dayLabel = sortedDays.map(_dayLabel).join(', ');
    return '$dayLabel \u2022 $timeLabel';
  }

  String _dayLabel(int day) {
    switch (day) {
      case 0:
        return 'Sun';
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      default:
        return 'Day';
    }
  }

  Future<void> _openMode(Mode mode) async {
    final result = await context.push<bool>(
      '/modes/edit',
      extra: ModeSettingScreenArgs(mode: mode),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${mode.name} updated')));
    }
  }

  Future<void> _deleteMode(Mode mode) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete mode?'),
        content: Text('Delete "${mode.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _repository.delete(mode.id);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${mode.name} deleted')));
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _startMode(Mode mode) async {
    if (mode.appBlocker.enabled && mode.appBlocker.blockedTargets.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Add targets to ${mode.name} before starting App Blocker.'),
        ),
      );
      return;
    }

    final controller = ref.read(modeSessionControllerProvider.notifier);
    await controller.start(mode);
    final state = ref.read(modeSessionControllerProvider);
    if (!mounted) {
      return;
    }
    if (state.isActive && state.active?.modeId == mode.id) {
      context.push(
        '/modes/session',
        extra: ModeSessionRouteArgs(
          mode: mode,
          entry: ModeSessionEntry.quickStart,
        ),
      );
    } else if (state.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.errorMessage!)),
      );
    }
  }

  Future<void> _onScheduleToggle(Mode mode, bool enabled) async {
    final updated = mode.copyWith(
      schedule: mode.schedule.copyWith(enabled: enabled),
    );
    await _repository.upsert(updated);
    if (!mounted) {
      return;
    }
    final message = enabled
        ? 'Schedule enabled for ${mode.name}'
        : 'Schedule disabled for ${mode.name}';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createMode() async {
    final template = await showModalBottomSheet<ModeType>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TemplateCard(
                  icon: Icons.nightlight_round,
                  title: 'Pre-Sleep',
                  subtitle: 'Wind down with white noise',
                  onTap: () => Navigator.of(context).pop(ModeType.preSleep),
                ),
                const SizedBox(height: 12),
                _TemplateCard(
                  icon: Icons.school,
                  title: 'Focus',
                  subtitle: 'Block distractions and lock in',
                  onTap: () => Navigator.of(context).pop(ModeType.focus),
                ),
                const SizedBox(height: 12),
                _TemplateCard(
                  icon: Icons.tune,
                  title: 'Custom',
                  subtitle: 'Start from scratch',
                  onTap: () => Navigator.of(context).pop(ModeType.custom),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (template == null || !mounted) {
      return;
    }

    Mode draft;
    switch (template) {
      case ModeType.preSleep:
        draft = applyTemplate(ModeType.preSleep);
        break;
      case ModeType.focus:
        draft = applyTemplate(ModeType.focus);
        break;
      case ModeType.custom:
        draft = applyTemplate(ModeType.custom);
        break;
    }

    final result = await context.push<bool>(
      '/modes/edit',
      extra: ModeSettingScreenArgs(draft: draft),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Mode saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ModeSessionState sessionState = ref.watch(modeSessionControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Modes')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ValueListenableBuilder<List<Mode>>(
                valueListenable: _repository.modes,
                builder: (context, modes, _) {
                  final theme = Theme.of(context);
                  final children = <Widget>[
                    _buildQuickStartSection(modes, sessionState),
                    const SizedBox(height: 24),
                    Text('Schedules', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                  ];

                  if (modes.isEmpty) {
                    children.add(
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: const Text('No modes yet'),
                        ),
                      ),
                    );
                  } else {
                    for (var index = 0; index < modes.length; index++) {
                      final mode = modes[index];
                      children.add(
                        _ModeListTile(
                          mode: mode,
                          icon: _iconForMode(mode),
                          subtitle: _subtitleForMode(mode),
                          scheduleLabel: _scheduleLabel(mode),
                          scheduleEnabled: mode.schedule.enabled,
                          isActive: sessionState.isActive &&
                              sessionState.active?.modeId == mode.id,
                          onTap: () => _openMode(mode),
                          onScheduleToggle: (enabled) =>
                              _onScheduleToggle(mode, enabled),
                          onDelete: mode.isBuiltIn
                              ? null
                              : () => _deleteMode(mode),
                        ),
                      );
                      if (index != modes.length - 1) {
                        children.add(const SizedBox(height: 12));
                      }
                    }
                  }

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: children,
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createMode,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ModeListTile extends StatelessWidget {
  const _ModeListTile({
    required this.mode,
    required this.icon,
    required this.subtitle,
    required this.scheduleLabel,
    required this.scheduleEnabled,
    required this.isActive,
    required this.onTap,
    required this.onScheduleToggle,
    this.onDelete,
  });

  final Mode mode;
  final IconData icon;
  final String subtitle;
  final String scheduleLabel;
  final bool scheduleEnabled;
  final bool isActive;
  final VoidCallback onTap;
  final ValueChanged<bool> onScheduleToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final BorderSide borderSide = isActive
        ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
        : BorderSide.none;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: borderSide,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(radius: 24, child: Icon(icon, size: 28)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mode.name,
                                    style: theme.textTheme.titleMedium,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          subtitle,
                                          style: theme.textTheme.bodyMedium,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (isActive) ...[
                                        const SizedBox(width: 8),
                                        _ActiveBadge(color: theme.colorScheme.primary),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (onDelete != null)
                              PopupMenuButton<String>(
                                onSelected: (_) => onDelete?.call(),
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _ScheduleDaysIndicator(
                              schedule: mode.schedule,
                              enabled: scheduleEnabled,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                scheduleLabel,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Switch.adaptive(
                              value: scheduleEnabled,
                              onChanged: onScheduleToggle,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        'Active',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _ScheduleDaysIndicator extends StatelessWidget {
  const _ScheduleDaysIndicator({
    required this.schedule,
    required this.enabled,
  });

  final ModeSchedule schedule;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const displayOrder = [1, 2, 3, 4, 5, 6, 0];

    final Set<int> selectedDays;
    if (!enabled) {
      selectedDays = const <int>{};
    } else if (schedule.daily) {
      selectedDays = {0, 1, 2, 3, 4, 5, 6};
    } else {
      selectedDays = schedule.days.toSet();
    }

    final Color selectedColor = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(displayOrder.length, (index) {
        final dayIndex = displayOrder[index];
        final bool isSelected = selectedDays.contains(dayIndex);
        return Padding(
          padding: EdgeInsets.only(right: index < displayOrder.length - 1 ? 4 : 0),
          child: Text(
            dayLetters[dayIndex],
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? selectedColor : AppColors.surfaceA60,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        );
      }),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
