import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';
import 'package:willup/features/modes/providers/modes_permissions_provider.dart';
import 'package:willup/shared/permissions/widgets/permission_wizard.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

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
      parts.add('$minutes min');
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
            const SizedBox(height: 4),
            Text(
              'Pick a mode here to start instantly without changing schedules.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (modes.isEmpty)
              const Text(
                'No modes available yet. Create a mode to get started.',
              )
            else ...[
              DropdownButtonFormField<String>(
                key: ValueKey(selectedMode?.id ?? 'none'),
                initialValue: selectedMode?.id,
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
                        final modeToStart = selectedMode;
                        Widget button = FilledButton(
                          onPressed: hasSession
                              ? null
                              : () => _startQuickStartMode(modeToStart),
                          child: const Text('Start'),
                        );
                        if (hasSession) {
                          button = Tooltip(
                            message: 'A session is already active',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  _showActiveSessionSnack(sessionState),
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
        sessionState.mode ??
        (activeModeId != null ? _repository.getById(activeModeId) : null);
    showReplacingSnackBar(
      context,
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

  // UPDATED: don't repeat days; use Today/Tomorrow for single occurrence,
  // Daily • time for daily; otherwise just show the time (days are in MTWTFSS).
  String _scheduleLabel(Mode mode) {
    final schedule = mode.schedule;

    // Case 4: Schedule off
    if (!schedule.enabled) return 'Schedule off';

    final timeLabel = schedule.time.format();

    // Recurring (daily or specific days): label is only the time;
    // MTWTFSS is shown by the indicator.
    if (schedule.daily || schedule.days.isNotEmpty) {
      return timeLabel; // just "HH:MM"
    }

    // One-off today/tomorrow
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

  Future<void> _openMode(Mode mode) async {
    final result = await context.push<bool>(
      '/modes/edit',
      extra: ModeSettingScreenArgs(mode: mode),
    );
    if (result == true && mounted) {
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('${mode.name} updated')),
      );
    }
  }

  Future<void> _deleteMode(Mode mode) async {
    final bool isActiveMode =
        ref.read(modeSessionControllerProvider).active?.modeId == mode.id;
    if (isActiveMode) {
      showReplacingSnackBar(
        context,
        SnackBar(
          content: Text(
            'Stop the active session for ${mode.name} before deleting it.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete mode?'),
        content: Text('Delete "${mode.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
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
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('${mode.name} deleted')),
      );
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }
      showReplacingSnackBar(
        context,
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _startMode(Mode mode) async {
    if (mode.appBlocker.enabled && mode.appBlocker.blockedTargets.isEmpty) {
      if (!mounted) {
        return;
      }
      showReplacingSnackBar(
        context,
        SnackBar(
          content: Text(
            'Add targets to ${mode.name} before starting App Blocker.',
          ),
        ),
      );
      return;
    }

    final controller = ref.read(modeSessionControllerProvider.notifier);
    await controller.start(mode);
    if (!mounted) {
      return;
    }
    final state = ref.read(modeSessionControllerProvider);
    if (state.isActive && state.active?.modeId == mode.id) {
      context.push(
        '/modes/session',
        extra: ModeSessionRouteArgs(
          mode: mode,
          entry: ModeSessionEntry.quickStart,
        ),
      );
    } else if (state.errorMessage != null) {
      showReplacingSnackBar(
        context,
        SnackBar(content: Text(state.errorMessage!)),
      );
    }
  }

  Future<void> _onScheduleToggle(Mode mode, bool enabled) async {
    final bool hasSelection = mode.schedule.hasSelectedDays;
    if (enabled && !hasSelection) {
      showReplacingSnackBar(
        context,
        const SnackBar(
          content: Text('Set the schedule day and time first.'),
        ),
      );
      return;
    }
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
    showReplacingSnackBar(
      context,
      SnackBar(content: Text(message)),
    );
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
      showReplacingSnackBar(
        context,
        const SnackBar(content: Text('Mode saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ModeSessionState sessionState = ref.watch(
      modeSessionControllerProvider,
    );
    final permissionsAsync = ref.watch(hasAllModesPermissionsProvider);
    final onboardingCompletedAsync = ref.watch(
      modesPermissionOnboardingCompletedProvider,
    );

    // Determine if we should show FAB (only when showing modes list)
    final shouldShowFab = permissionsAsync.maybeWhen(
      data: (hasAllPermissions) => hasAllPermissions,
      orElse: () => false,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Modes')),
      body: SafeArea(
        child: permissionsAsync.when(
          data: (hasAllPermissions) {
            return onboardingCompletedAsync.when(
              data: (onboardingCompleted) {
                // If permissions missing and onboarding not completed, show setup screen
                if (!hasAllPermissions && !onboardingCompleted) {
                  return _buildPermissionSetup(context, ref);
                }

                // If permissions revoked after onboarding, show setup screen again
                if (!hasAllPermissions && onboardingCompleted) {
                  return _buildPermissionSetup(context, ref);
                }

                // All permissions granted or user skipped - show modes list
                return _buildModesList(context, sessionState);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  const Center(child: CircularProgressIndicator()),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              const Center(child: CircularProgressIndicator()),
        ),
      ),
      floatingActionButton: shouldShowFab
          ? FloatingActionButton(
              heroTag: 'modes_fab',
              onPressed: _createMode,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  /// Build permission setup screen (shows button to open modal)
  Widget _buildPermissionSetup(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.block,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Permissions Required',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'WillUp needs special permissions to block apps and keep you focused.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => _showPermissionModal(context, ref),
              icon: const Icon(Icons.security),
              label: const Text('Setup Permissions'),
            ),
          ],
        ),
      ),
    );
  }

  /// Show permission wizard modal
  Future<void> _showPermissionModal(BuildContext context, WidgetRef ref) async {
    final service = ref.read(permissionServiceProvider);
    final initialSnapshot = await service.checkPermissions(
      PermissionKeys.appBlockerPermissions,
    );

    if (!context.mounted) return;

    final granted = await showPermissionWizard(
      context: context,
      steps: service.appBlockerPermissionSteps,
      initialSnapshot: initialSnapshot,
      requestPermissions: (keys) async {
        return await service.requestPermissions(keys);
      },
      loadPermissions: () async {
        return await service.checkPermissions(
          PermissionKeys.appBlockerPermissions,
        );
      },
      onComplete: () async {
        await service.setFeatureOnboarded('appBlocker');
      },
      dismissible: true,
    );

    if (granted == true) {
      // Refresh providers after successful completion
      ref.invalidate(hasAllModesPermissionsProvider);
      ref.invalidate(modesPermissionOnboardingCompletedProvider);
      ref.invalidate(modesPermissionsSnapshotProvider);
    }
  }

  /// Build modes list
  Widget _buildModesList(BuildContext context, ModeSessionState sessionState) {
    return _loading
        ? const Center(child: CircularProgressIndicator())
        : ValueListenableBuilder<List<Mode>>(
            valueListenable: _repository.modes,
            builder: (context, modes, _) {
              final theme = Theme.of(context);
              final children = <Widget>[
                _buildQuickStartSection(modes, sessionState),
                const SizedBox(height: 24),
                Text('Schedules', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Tap a mode to edit settings. Use the switch to turn its schedule on or off.',
                  style: theme.textTheme.bodySmall,
                ),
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
                      isActive:
                          sessionState.isActive &&
                          sessionState.active?.modeId == mode.id,
                      onTap: () => _openMode(mode),
                      onScheduleToggle: (enabled) =>
                          _onScheduleToggle(mode, enabled),
                      onDelete: mode.isBuiltIn ? null : () => _deleteMode(mode),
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

    // Card border highlights when active
    final BorderSide borderSide = isActive
        ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
        : BorderSide.none;

    // Show MTWTFSS indicator only for recurring schedules (daily or selected days)
    final bool showDaysIndicator =
        scheduleEnabled &&
        (mode.schedule.daily || mode.schedule.days.isNotEmpty);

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
                  // LEFT: icon with "Active" badge underneath
                  Column(
                    children: [
                      CircleAvatar(radius: 24, child: Icon(icon, size: 28)),
                      const SizedBox(height: 8),
                      if (isActive)
                        _ActiveBadge(color: theme.colorScheme.primary),
                    ],
                  ),
                  const SizedBox(width: 16),

                  // RIGHT: title, subtitle, schedule section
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
                                  Text(
                                    subtitle, // e.g., "50 min • White noise"
                                    style: theme.textTheme.bodyMedium,
                                    overflow: TextOverflow.ellipsis,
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

                        // SCHEDULE ROW
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (showDaysIndicator) ...[
                              _ScheduleDaysIndicator(
                                schedule: mode.schedule,
                                enabled: scheduleEnabled,
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Text(
                                // This is already computed outside and passed in:
                                // One of: "MTWTFSS • HH:MM", "Today • HH:MM",
                                // "Tomorrow • HH:MM", "Schedule off"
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
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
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
  const _ScheduleDaysIndicator({required this.schedule, required this.enabled});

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
          padding: EdgeInsets.only(
            right: index < displayOrder.length - 1 ? 4 : 0,
          ),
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
