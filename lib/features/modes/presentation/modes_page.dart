import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_start_service.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';
import 'package:willup/features/modes/presentation/widgets/mode_start_confirmation_dialog.dart';
import 'package:willup/features/modes/providers/modes_permissions_provider.dart';
import 'package:willup/shared/utils/duration_formatter.dart';
import 'package:willup/shared/permissions/helpers/permission_wizard_helper.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';
import 'package:willup/shared/widgets/confirmation_dialog.dart';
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
    final parts = <String>[];
    parts.add(DurationFormatter.formatDuration(mode.duration));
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

  String _modeUpdateMessage(Mode mode) {
    final scheduleMessage = _scheduledStartMessage(mode);
    return scheduleMessage ?? 'Mode updated';
  }

  String? _scheduledStartMessage(Mode mode) {
    final nextStart = _nextScheduledStart(mode);
    if (nextStart == null) {
      return null;
    }

    final now = DateTime.now();
    final difference = nextStart.difference(now);
    if (difference.isNegative) {
      return null;
    }

    if (difference.inMinutes < 1) {
      return 'Mode will start in less than a minute';
    }

    final timeUntil = DurationFormatter.formatTimeUntil(difference);
    return 'Mode will start in $timeUntil';
  }

  DateTime? _nextScheduledStart(Mode mode) {
    final schedule = mode.schedule;
    if (!schedule.enabled) {
      return null;
    }

    final now = DateTime.now();
    final hour = schedule.time.hour24;
    final minute = schedule.time.minute;
    final baseDays = schedule.daily || schedule.days.isEmpty
        ? List<int>.generate(7, (index) => index)
        : schedule.days;

    for (var offset = 0; offset < 7; offset++) {
      final candidate = DateTime(
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      ).add(Duration(days: offset));

      final weekday = candidate.weekday % 7; // Convert Sunday -> 0
      if (!baseDays.contains(weekday)) {
        continue;
      }
      if (candidate.isBefore(now)) {
        continue;
      }
      return candidate;
    }

    return null;
  }

  Future<void> _openMode(Mode mode) async {
    final result = await context.push<bool>(
      '/modes/edit',
      extra: ModeSettingScreenArgs(mode: mode),
    );
    if (result == true && mounted) {
      final updatedMode = _repository.getById(mode.id) ?? mode;
      showSnackBar(context, _modeUpdateMessage(updatedMode));
    }
  }

  Future<void> _deleteMode(Mode mode) async {
    final bool isActiveMode =
        ref.read(modeSessionControllerProvider).active?.modeId == mode.id;
    if (isActiveMode) {
      showSnackBar(
        context,
        'Stop the active session for ${mode.name} before deleting it.',
      );
      return;
    }

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Delete mode?',
      message: 'Delete "${mode.name}"? This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _repository.delete(mode.id);
      if (!mounted) {
        return;
      }
      showSnackBar(context, '${mode.name} deleted');
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }
      showSnackBar(context, error.message);
    }
  }

  Future<void> _resetMode(Mode mode) async {
    final bool isActiveMode =
        ref.read(modeSessionControllerProvider).active?.modeId == mode.id;
    if (isActiveMode) {
      showSnackBar(
        context,
        'Stop the active session for ${mode.name} before resetting it.',
      );
      return;
    }

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Reset mode?',
      message:
          'Reset "${mode.name}" to its default settings? This cannot be undone.',
      confirmText: 'Reset',
      isDestructive: true,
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
      showSnackBar(context, '${mode.name} reset to default');
    } catch (error) {
      if (!mounted) {
        return;
      }
      showSnackBar(context, 'Failed to reset ${mode.name}');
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
      showSnackBar(context, result.errorMessage!);
    }
  }

  // Tapping the mode card starts the mode (with confirmation) or resumes active session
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
      return;
    }

    // Check if another session is already running
    if (sessionState.isActive) {
      showSnackBar(context, 'An active session is already running.');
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
      showSnackBar(context, 'Mode saved');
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
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppTokens.s6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.block, size: 80, color: theme.colorScheme.primary),
            SizedBox(height: AppTokens.s6),
            Text(
              'Permissions Required',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTokens.s3),
            Text(
              'WillUp needs special permissions to block apps and keep you focused.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTokens.s7),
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
    await showFeaturePermissionWizard(
      context: context,
      ref: ref,
      permissionKeys: PermissionKeys.appBlockerPermissions,
      featureName: 'appBlocker',
      permissionStepsGetter: (service) => service.appBlockerPermissionSteps,
      onPermissionGranted: (ref) {
        ref.invalidate(hasAllModesPermissionsProvider);
        ref.invalidate(modesPermissionOnboardingCompletedProvider);
        ref.invalidate(modesPermissionsSnapshotProvider);
      },
    );
  }

  /// Build modes list
  Widget _buildModesList(BuildContext context, ModeSessionState sessionState) {
    return _loading
        ? const Center(child: CircularProgressIndicator())
        : ValueListenableBuilder<List<Mode>>(
            valueListenable: _repository.modes,
            builder: (context, modes, _) {
              final children = <Widget>[];

              if (modes.isEmpty) {
                children.add(
                  Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: AppTokens.s7),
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
                      onEdit: () => _openMode(mode),
                      onDelete: mode.isBuiltIn ? null : () => _deleteMode(mode),
                      onReset: mode.isBuiltIn ? () => _resetMode(mode) : null,
                    ),
                  );
                  if (index != modes.length - 1) {
                    children.add(SizedBox(height: AppTokens.s3));
                  }
                }
              }

              return ListView(
                padding: AppTokens.paddingCard,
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
    required this.onEdit,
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
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Card border highlights when active
    final borderColor =
        isActive ? theme.colorScheme.primary : AppColorsNew.borderDefault;
    final borderWidth = isActive
        ? AppTokens.borderWidthStrong
        : AppTokens.borderWidth;

    // Show MTWTFSS indicator only for recurring schedules (daily or selected days)
    final bool showDaysIndicator =
        scheduleEnabled &&
        (mode.schedule.daily || mode.schedule.days.isNotEmpty);

    return Container(
      decoration: BoxDecoration(
        color: AppColorsNew.surface75,
        borderRadius: AppTokens.radiusCard,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Material(
        color: AppColorsNew.transparent,
        child: InkWell(
          borderRadius: AppTokens.radiusCard,
          onTap: onTap,
          hoverColor: AppColorsNew.surface200,
          child: Padding(
            padding: AppTokens.paddingCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // LEFT: icon with "Active" badge underneath
                    Column(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColorsNew.surface200,
                          child: Icon(
                            icon,
                            size: 28,
                            color: AppColorsNew.foreground,
                          ),
                        ),
                        SizedBox(height: AppTokens.s2),
                        if (isActive) const _ActiveBadge(),
                      ],
                    ),
                    SizedBox(width: AppTokens.s4),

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
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: AppTokens.s1),
                                    Text(
                                      subtitle, // e.g., "50 min • White noise"
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: AppColorsNew.foregroundLight,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              // Three-dot menu: Edit + Reset (default modes) or Edit + Delete (custom modes)
                              OverflowMenuButton(
                                items: [
                                  const OverflowMenuItem(
                                    value: 'edit',
                                    label: 'Edit',
                                  ),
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
                                  if (value == 'edit') {
                                    onEdit();
                                  } else if (value == 'delete') {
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
                                  SizedBox(width: AppTokens.s3),
                                ],
                                Expanded(
                                  child: Text(
                                    scheduleLabel,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColorsNew.foregroundLight,
                                    ),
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
      ),
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge();

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTokens.s2,
        vertical: AppTokens.s1,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: AppTokens.radiusButton,
        border: Border.all(
          color: accent.withValues(alpha: 0.4),
          width: AppTokens.borderWidth,
        ),
      ),
      child: Text(
        'Active',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: accent,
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
    final accent = Theme.of(context).colorScheme.primary;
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

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(displayOrder.length, (index) {
        final dayIndex = displayOrder[index];
        final bool isSelected = selectedDays.contains(dayIndex);
        return Padding(
          padding: EdgeInsets.only(
            right: index < displayOrder.length - 1 ? AppTokens.s1 : 0,
          ),
          child: Text(
            dayLetters[dayIndex],
            style: TextStyle(
              fontSize: AppTokens.fontSm,
              color: isSelected ? accent : AppColorsNew.foregroundMuted,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        );
      }),
    );
  }
}
