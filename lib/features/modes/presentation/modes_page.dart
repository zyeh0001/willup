import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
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

  Color _iconColorForMode(ModeType type) {
    switch (type) {
      case ModeType.preSleep:
        return const Color(0xFF9C7CF4); // Purple for sleep
      case ModeType.focus:
        return const Color(0xFF42A5F5); // Blue for focus
      case ModeType.custom:
        return AppColorsNew.brand; // Teal for custom
    }
  }

  Color _iconBgColorForMode(ModeType type) {
    switch (type) {
      case ModeType.preSleep:
        return const Color(0xFF2D1F4A); // Dark purple for sleep
      case ModeType.focus:
        return const Color(0xFF1A2D3D); // Dark blue for focus
      case ModeType.custom:
        return AppColorsNew.brand.withValues(alpha: 0.15);
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0 && minutes > 0) {
      return '$hours';
    } else if (hours > 0) {
      return '$hours';
    } else {
      return '$minutes';
    }
  }

  String _formatDurationUnit(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0 && minutes > 0) {
      return 'h ${minutes}m';
    } else if (hours > 0) {
      return 'h';
    } else {
      return ' min';
    }
  }

  String _getAudioLabel(Mode mode) {
    // External music takes priority
    if (mode.externalMusicSource != null) {
      return 'External music';
    }

    // White noise with a specific sound
    if (mode.whiteNoise && mode.whiteNoiseSound != null) {
      return _getSoundName(mode.whiteNoiseSound!);
    }

    // White noise enabled but no specific sound
    if (mode.whiteNoise) {
      return 'White noise';
    }

    return 'No audio';
  }

  String _getSoundName(AlarmSound sound) {
    return sound.when(
      systemRingtone: (ringtoneId, loop) => 'System sound',
      appAsset: (assetPath, loop) {
        final assetSounds = AppAssetSoundService.getWhiteNoiseSounds();
        final match = assetSounds
            .where((s) => s.assetPath == assetPath)
            .firstOrNull;
        return match?.title ?? 'App sound';
      },
      fileUri: (uri, loop) {
        final fileName = uri.split('/').last;
        return fileName.isNotEmpty ? fileName : 'Custom sound';
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentSecondary = theme.colorScheme.secondary;
    final iconColor = _iconColorForMode(mode.type);
    final iconBgColor = _iconBgColorForMode(mode.type);
    final mutedColor = AppColorsNew.foregroundMuted;
    final primaryColor = AppColorsNew.foreground;

    // Show MTWTFSS indicator only for recurring schedules
    final bool showDaysIndicator =
        scheduleEnabled &&
        (mode.schedule.daily || mode.schedule.days.isNotEmpty);

    // Build feature list with active state
    final hasAudio = mode.whiteNoise || mode.externalMusicSource != null;
    final hasBlocking = mode.appBlockerEnabled && mode.blockedTargets.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColorsNew.surface100,
            AppColorsNew.surface75,
          ],
        ),
        borderRadius: AppTokens.radiusCardLg,
        border: Border.all(
          color: isActive
              ? accentSecondary.withValues(alpha: 0.6)
              : AppColorsNew.borderDefault.withValues(alpha: 0.7),
          width: AppTokens.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColorsNew.borderDefault.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: AppColorsNew.transparent,
        child: InkWell(
          borderRadius: AppTokens.radiusCardLg,
          onTap: onTap,
          hoverColor: AppColorsNew.surface200,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Active badge at top (if active)
                if (isActive) ...[
                  _ActiveBadge(color: accentSecondary),
                  SizedBox(height: AppTokens.s3),
                ],

                // Main content row: Icon + Name/Duration + Menu
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Mode icon (rounded square)
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: iconBgColor,
                        borderRadius: BorderRadius.circular(AppTokens.rLg),
                      ),
                      child: Icon(
                        icon,
                        size: 32,
                        color: iconColor,
                      ),
                    ),
                    SizedBox(width: AppTokens.s3),

                    // Name and duration
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Mode name (large, same color as icon)
                          Text(
                            mode.name,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: iconColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          // Duration (smaller, with unit - same color)
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: _formatDuration(mode.duration),
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w400,
                                    color: primaryColor,
                                  ),
                                ),
                                TextSpan(
                                  text: _formatDurationUnit(mode.duration),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Three-dot menu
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

                // Schedule row: Days indicator + time on the right (only show when schedule is set)
                if (showDaysIndicator) ...[
                  SizedBox(height: AppTokens.s3),
                  Row(
                    children: [
                      _DaySelector(
                        schedule: mode.schedule,
                        enabled: scheduleEnabled,
                        activeColor: accentSecondary,
                        inactiveColor: mutedColor,
                      ),
                      if (scheduleLabel.isNotEmpty) ...[
                        SizedBox(width: AppTokens.s3),
                        Text(
                          scheduleLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColorsNew.foregroundLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],

                SizedBox(height: AppTokens.s3),

                // Settings badges row (STRICT first, then audio, then app block)
                Wrap(
                  spacing: AppTokens.s2,
                  runSpacing: AppTokens.s2,
                  children: [
                    if (mode.strictMode)
                      const _SettingBadge(
                        icon: Icons.lock,
                        label: 'Strict',
                        color: AppColorsNew.warning,
                      ),
                    if (hasAudio)
                      _SettingBadge(
                        icon: Icons.music_note,
                        label: _getAudioLabel(mode),
                        color: AppColorsNew.foregroundLight,
                      ),
                    if (hasBlocking)
                      _SettingBadge(
                        icon: Icons.block,
                        label: '${mode.blockedTargets.length} blocked',
                        color: AppColorsNew.foregroundLight,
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

class _SettingBadge extends StatelessWidget {
  const _SettingBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.s2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTokens.rFull),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: AppTokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: AppTokens.fontXs,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveBadge extends StatefulWidget {
  const _ActiveBadge({required this.color});

  final Color color;

  @override
  State<_ActiveBadge> createState() => _ActiveBadgeState();
}

class _ActiveBadgeState extends State<_ActiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.s2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTokens.rFull),
        border: Border.all(
          color: widget.color.withValues(alpha: 0.6),
          width: AppTokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final scale = 0.8 + (_pulse.value * 0.4);
              final opacity = 0.6 + (_pulse.value * 0.4);
              return Opacity(
                opacity: opacity,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(AppTokens.rFull),
              ),
            ),
          ),
          SizedBox(width: AppTokens.s1),
          Text(
            'ACTIVE',
            style: theme.textTheme.labelSmall?.copyWith(
              color: widget.color,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _DaySelector extends StatelessWidget {
  const _DaySelector({
    required this.schedule,
    required this.enabled,
    required this.activeColor,
    required this.inactiveColor,
  });

  final ModeSchedule schedule;
  final bool enabled;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    // Display order: M T W T F S S (Monday first)
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const displayOrder = [1, 2, 3, 4, 5, 6, 0]; // Mon-Sun
    const double daySize = AppTokens.s7;

    final Set<int> selectedDays;
    if (!enabled) {
      selectedDays = const <int>{};
    } else if (schedule.daily) {
      selectedDays = {0, 1, 2, 3, 4, 5, 6};
    } else {
      selectedDays = schedule.days.toSet();
    }

    final dayBackground = enabled
        ? AppColorsNew.surface100.withValues(alpha: 0.55)
        : AppColorsNew.surface100.withValues(alpha: 0.35);
    final inactiveBorder = enabled
        ? AppColorsNew.foregroundMuted.withValues(alpha: 0.5)
        : inactiveColor;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(7, (index) {
        final dayIndex = displayOrder[index];
        final isSelected = selectedDays.contains(dayIndex);

        return Padding(
          padding: EdgeInsets.only(right: index < 6 ? AppTokens.s1 : 0),
          child: Container(
            width: daySize,
            height: daySize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.1)
                  : dayBackground,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? activeColor : inactiveBorder,
                width: AppTokens.borderWidth,
              ),
            ),
            child: Text(
              dayLetters[dayIndex],
              style: TextStyle(
                fontSize: AppTokens.fontSm,
                color: isSelected ? activeColor : inactiveColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }),
    );
  }
}

