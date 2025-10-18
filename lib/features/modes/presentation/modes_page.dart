import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/features/modes/data/app_blocker_store.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/app_blocker_session_manager.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/app_blocker/app_blocker_setup_wizard.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';

class ModesPage extends StatefulWidget {
  const ModesPage({super.key});

  @override
  State<ModesPage> createState() => _ModesPageState();
}

class _ModesPageState extends State<ModesPage> {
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

  Widget _buildQuickStartSection(List<Mode> modes) {
    final theme = Theme.of(context);
    final selectedMode = _selectedQuickStartMode(modes);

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
                    FilledButton(
                      onPressed: () => _startQuickStartMode(selectedMode),
                      child: const Text('Start'),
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

    final bool appBlockerSupported =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    if (appBlockerSupported && mode.appBlocker.enabled) {
      final sessionManager = AppBlockerSessionManager();
      try {
        final snapshot = await sessionManager.startSession(
          modeId: mode.id,
          settings: mode.appBlocker,
          strictMode: mode.strictMode,
        );
        await sessionManager.stopSession(mode.id);
        await sessionManager.dispose();
        if (!snapshot.allGranted) {
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Grant App Blocker permissions before starting ${mode.name}.'),
            ),
          );
          return;
        }
      } catch (error, stackTrace) {
        debugPrint('ModesPage: failed to preflight App Blocker $error');
        debugPrintStack(stackTrace: stackTrace);
        await sessionManager.dispose();
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to start App Blocker for ${mode.name}.'),
          ),
        );
        return;
      }
    }

    if (!mounted) {
      return;
    }
    context.push('/modes/session', extra: mode);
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
                    _buildQuickStartSection(modes),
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
    required this.onTap,
    required this.onScheduleToggle,
    this.onDelete,
  });

  final Mode mode;
  final IconData icon;
  final String subtitle;
  final String scheduleLabel;
  final bool scheduleEnabled;
  final VoidCallback onTap;
  final ValueChanged<bool> onScheduleToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                  // Icon
                  CircleAvatar(radius: 24, child: Icon(icon, size: 28)),
                  const SizedBox(width: 16),
                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ROW 1: (Name + Subtitle)  |  ⋮ menu
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left: Name + Subtitle stacked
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
                                  Text(
                                    subtitle,
                                    style: theme.textTheme.bodyMedium,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            // Right: menu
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
                        // ROW 2: schedule info  |  switch
                        Row(
                          children: [
                            // Left: schedule label
                            Expanded(
                              child: Text(
                                scheduleLabel,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Right: switch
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
