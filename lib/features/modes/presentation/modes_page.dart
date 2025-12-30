import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_start_service.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';
import 'package:willup/features/modes/presentation/widgets/mode_start_confirmation_dialog.dart';
import 'package:willup/features/modes/providers/modes_permissions_provider.dart';
import 'package:willup/shared/permissions/widgets/permission_wizard.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';
import 'package:willup/shared/widgets/overflow_menu_button.dart';

class ModesPage extends ConsumerStatefulWidget {
  const ModesPage({super.key});

  @override
  ConsumerState<ModesPage> createState() => _ModesPageState();
}

class _ModesPageState extends ConsumerState<ModesPage> {
  final ModesRepository _repository = ModesRepository.instance;
  bool _loading = true;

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
    setState(() {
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

  // Returns schedule label: time for recurring schedules, or empty if disabled
  String _scheduleLabel(Mode mode) {
    final schedule = mode.schedule;

    // If schedule is disabled, return empty string (display will show duration only)
    if (!schedule.enabled) return '';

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
        const SnackBar(content: Text('Mode updated')),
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
      showReplacingSnackBar(context, SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _resetMode(Mode mode) async {
    final bool isActiveMode =
        ref.read(modeSessionControllerProvider).active?.modeId == mode.id;
    if (isActiveMode) {
      showReplacingSnackBar(
        context,
        SnackBar(
          content: Text(
            'Stop the active session for ${mode.name} before resetting it.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset mode?'),
        content: Text(
          'Reset "${mode.name}" to its default settings? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      // Apply the default template to reset the mode
      final resetMode = applyTemplate(mode.type, base: mode);
      await _repository.upsert(resetMode);
      if (!mounted) {
        return;
      }
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('${mode.name} reset to default')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('Failed to reset ${mode.name}')),
      );
    }
  }

  Future<void> _startMode(Mode mode) async {
    final result = await ModeStartService.startMode(mode: mode, ref: ref);
    if (!mounted) {
      return;
    }
    if (result.started) {
      context.push(
        '/modes/session',
        extra: ModeSessionRouteArgs(
          mode: mode,
          entry: ModeSessionEntry.quickStart,
        ),
      );
    } else if (result.errorMessage != null) {
      showReplacingSnackBar(
        context,
        SnackBar(content: Text(result.errorMessage!)),
      );
    }
  }

  // Tapping the mode card redirects to session if active, otherwise opens edit
  Future<void> _onModeCardTap(Mode mode) async {
    // Check if this mode is currently active
    final sessionState = ref.read(modeSessionControllerProvider);
    final isActiveMode =
        sessionState.isActive && sessionState.active?.modeId == mode.id;

    if (isActiveMode) {
      // If this mode is active, navigate to the session screen
      context.push(
        '/modes/session',
        extra: ModeSessionRouteArgs(mode: mode, entry: ModeSessionEntry.resume),
      );
    } else {
      // Otherwise, open edit mode
      await _openMode(mode);
    }
  }

  // Tapping the mode icon starts the mode (with confirmation)
  Future<void> _onModeIconTap(Mode mode) async {
    // Check if a session is already active
    final sessionState = ref.read(modeSessionControllerProvider);
    if (sessionState.isActive) {
      showReplacingSnackBar(
        context,
        const SnackBar(content: Text('A session is already active')),
      );
      return;
    }

    // Show confirmation dialog
    final confirmed = await ModeStartConfirmationDialog.show(
      context: context,
      mode: mode,
      variant: ModeConfirmationVariant.quickStart,
    );

    if (!mounted || confirmed != true) {
      return;
    }

    // Start the mode
    await _startMode(mode);
  }

  Future<void> _createMode() async {
    // Navigate directly to Mode Settings with a custom mode draft
    final draft = createCustomModeDraft();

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
                Text('Modes', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Tap the Mode icon to start immediately.',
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
                      onTap: () => _onModeCardTap(mode),
                      onIconTap: () => _onModeIconTap(mode),
                      onDelete: mode.isBuiltIn ? null : () => _deleteMode(mode),
                      onReset: mode.isBuiltIn ? () => _resetMode(mode) : null,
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
    required this.onIconTap,
    this.onDelete,
    this.onReset,
  });

  final Mode mode;
  final IconData icon;
  final String subtitle;
  final String scheduleLabel;
  final bool scheduleEnabled;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onIconTap;
  final VoidCallback? onDelete;
  final VoidCallback? onReset;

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
                  // LEFT: icon with "Active" badge underneath - tap to start mode
                  Column(
                    children: [
                      InkWell(
                        onTap: onIconTap,
                        borderRadius: BorderRadius.circular(24),
                        child: CircleAvatar(
                          radius: 24,
                          child: Icon(icon, size: 28),
                        ),
                      ),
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
                                    style: theme.textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            // Three-dot menu for Delete (custom modes) or Reset (default modes)
                            if (onDelete != null || onReset != null)
                              OverflowMenuButton(
                                items: [
                                  if (onReset != null)
                                    const OverflowMenuItem(
                                      value: 'reset',
                                      label: 'Reset',
                                    ),
                                  if (onDelete != null)
                                    const OverflowMenuItem(
                                      value: 'delete',
                                      label: 'Delete',
                                    ),
                                ],
                                onSelected: (value) {
                                  if (value == 'delete') {
                                    onDelete?.call();
                                  } else if (value == 'reset') {
                                    onReset?.call();
                                  }
                                },
                              ),
                          ],
                        ),

                        // SCHEDULE ROW (no toggle, just display)
                        if (showDaysIndicator || scheduleLabel.isNotEmpty)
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
                                  scheduleLabel,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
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
