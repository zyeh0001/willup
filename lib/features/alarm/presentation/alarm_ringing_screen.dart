import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/alarm/services/active_alarm_resolver.dart';
import 'package:willup/features/alarm/services/alarm_conflict_checker.dart';
import 'package:willup/features/missions/services/mission_orchestrator.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

class AlarmRingingScreen extends ConsumerStatefulWidget {
  const AlarmRingingScreen({super.key, this.alarmId});

  /// Optional alarm ID for direct navigation (e.g., resuming from snooze).
  /// If provided, this alarm will be used instead of resolving via native service.
  final String? alarmId;

  @override
  ConsumerState<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends ConsumerState<AlarmRingingScreen> {
  late String _timeText;
  late String _dateText;
  Alarm? _cachedAlarm;
  bool _isResolvingAlarm = false;
  bool _isNavigating = false;

  /// True when user is waking up early from snooze (no active native alarm).
  /// In this mode, snooze button is hidden.
  bool _isEarlyWake = false;

  static const _alarmLoadTimeout = Duration(seconds: 2);

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday, $month ${date.day}';
  }

  @override
  void initState() {
    super.initState();

    // Prevent device from going back to sleep (with error handling)
    _enableWakeLock();

    // Get current time and date
    final now = DateTime.now();
    final hour = now.hour;
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    _timeText =
        '${displayHour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _dateText = _formatDate(now);

    // Note: Alarm sound is now managed by AlarmForegroundService (native)
    // It starts automatically when the alarm triggers, no need to call playAlarm()

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _synchronizeWithNativeAlarm();
    });
  }

  @override
  void dispose() {
    _disableWakeLock();
    super.dispose();
  }

  /// Enable wake lock with error handling
  Future<void> _enableWakeLock() async {
    try {
      await WakelockPlus.enable();
    } catch (e) {
      debugPrint('⚠️ Failed to enable wake lock: $e');
      // Continue even if wake lock fails - alarm should still function
    }
  }

  /// Disable wake lock with error handling to ensure cleanup
  Future<void> _disableWakeLock() async {
    try {
      await WakelockPlus.disable();
    } catch (e) {
      debugPrint('⚠️ Failed to disable wake lock: $e');
      // Log but don't throw - disposal should complete
    }
  }

  // Dismiss method removed - users MUST complete missions to stop alarm
  // This enforces the mission-based alarm flow

  Future<void> _goToMissions() async {
    // Prevent concurrent alarm resolution or navigation
    if (_isResolvingAlarm || _isNavigating) {
      debugPrint(
        '⚠️ Alarm resolution or navigation already in progress, ignoring button press',
      );
      return;
    }

    _isNavigating = true;
    try {
      final ringingAlarm = await _resolveCurrentAlarm();
      if (!mounted) return;

      if (ringingAlarm == null) {
        if (mounted) {
          showSnackBar(context, 'Alarm data still loading, please try again.');
        }
        return;
      }

      if (ringingAlarm.missions.isEmpty) {
        await _stopAlarmServiceSafely();
        if (!mounted) return;
        context.go('/missions');
        return;
      }

      // Verify this is still the active alarm before navigating
      // This prevents wrong alarm's mission from executing if another alarm fired
      final currentActiveId = await NativeAlarmService.getActiveAlarmId();
      if (currentActiveId != -1 && currentActiveId != ringingAlarm.nativeId) {
        // A different alarm is now active - re-sync and abort navigation
        debugPrint(
          '⚠️ Active alarm changed during resolution. Expected ${ringingAlarm.nativeId}, got $currentActiveId. Re-syncing...',
        );
        _cachedAlarm = null;
        _synchronizeWithNativeAlarm();
        return;
      }

      final orchestrator = MissionOrchestrator();
      final firstMission = ringingAlarm.missions.first;
      final missionRoute = orchestrator.getMissionExecutionRoute(firstMission);

      _cachedAlarm = ringingAlarm;
      await _stopAlarmServiceSafely();
      if (!mounted) return;

      context.go(
        missionRoute,
        extra: {
          'alarmId': ringingAlarm.id,
          'missionRequirement': firstMission,
          'missions': ringingAlarm.missions,
          'missionIndex': 0,
          'totalMissions': ringingAlarm.missions.length,
          'isEarlyWake': _isEarlyWake,
        },
      );
    } finally {
      _isNavigating = false;
    }
  }

  Future<void> _snooze() async {
    // Prevent concurrent alarm resolution or navigation
    if (_isResolvingAlarm || _isNavigating) {
      debugPrint(
        '⚠️ Alarm resolution or navigation already in progress, ignoring snooze',
      );
      return;
    }

    _isNavigating = true;
    try {
      final ringingAlarm = await _resolveCurrentAlarm();
      if (ringingAlarm == null || !ringingAlarm.snooze.enabled) {
        return;
      }

      final remainingSnoozes =
          ringingAlarm.snooze.maxCount - ringingAlarm.currentSnoozeCount;
      if (remainingSnoozes <= 0) {
        return;
      }

      final snoozeIntervalMinutes = ringingAlarm.snooze.intervalMinutes;
      final alarmId = ringingAlarm.id;
      final alarmLabel = ringingAlarm.label;
      final alarmSound = ringingAlarm.sound;
      final extraLoud = ringingAlarm.volumeRamp.enabled;
      final vibrationEnabled = ringingAlarm.vibration.enabled;

      await _stopAlarmServiceSafely();
      _cachedAlarm = null;

      if (!mounted) return;
      context.go('/alarms');

      if (mounted) {
        showSnackBar(context, 'Snoozed for $snoozeIntervalMinutes minutes');
      }

      var snoozeTime = DateTime.now().add(
        Duration(minutes: snoozeIntervalMinutes),
      );

      // Check for snooze conflicts with other alarms and auto-adjust if needed
      final alarms = await _loadAlarmsSnapshot();
      snoozeTime = AlarmConflictChecker.adjustSnoozeTimeForConflict(
        snoozeTime,
        alarms,
        alarmId,
      );

      final canSnooze = await ref
          .read(alarmsProvider.notifier)
          .incrementSnoozeCount(alarmId, snoozeTime);

      if (!canSnooze) {
        return;
      }

      // Set snooze state in native side so incoming alarms are queued
      final snoozeEndTimeMs = snoozeTime.millisecondsSinceEpoch;
      await NativeAlarmService.setSnoozeActive(
        alarmId,
        nativeId: ringingAlarm.nativeId,
        snoozeEndTimeMs: snoozeEndTimeMs,
      );

      String soundType;
      String soundUri;
      bool soundLoop;

      if (alarmSound is SystemRingtone) {
        soundType = 'systemRingtone';
        soundUri = alarmSound.ringtoneId;
        soundLoop = alarmSound.loop;
      } else if (alarmSound is AppAsset) {
        soundType = 'appAsset';
        soundUri = alarmSound.assetPath;
        soundLoop = alarmSound.loop;
      } else if (alarmSound is FileUri) {
        soundType = 'fileUri';
        soundUri = alarmSound.uri;
        soundLoop = alarmSound.loop;
      } else {
        soundType = 'systemRingtone';
        soundUri = 'default';
        soundLoop = true;
      }

      await NativeAlarmService.scheduleAlarm(
        id: ringingAlarm.nativeId,
        dateTime: snoozeTime,
        title: alarmLabel.isEmpty ? 'WillUp Alarm' : alarmLabel,
        soundType: soundType,
        soundUri: soundUri,
        soundLoop: soundLoop,
        extraLoud: extraLoud,
        vibrationEnabled: vibrationEnabled,
      );
    } finally {
      _isNavigating = false;
    }
  }

  Future<void> _dismissAlarmWithoutMissions() async {
    // Prevent concurrent alarm resolution or navigation
    if (_isResolvingAlarm || _isNavigating) {
      debugPrint(
        '⚠️ Alarm resolution or navigation already in progress, ignoring dismiss',
      );
      return;
    }

    _isNavigating = true;
    try {
      final alarm = await _resolveCurrentAlarm();
      if (alarm == null) return;

      _cachedAlarm = null;
      await _stopAlarmServiceSafely();

      // Check if this is a one-time alarm - disable it after dismissal
      final isOneTime = alarm.recurrence is OneTimeRecurrence;

      final updatedAlarm = alarm.copyWith(
        currentSnoozeCount: 0,
        enabled: isOneTime ? false : alarm.enabled,
      );
      try {
        await ref.read(alarmsProvider.notifier).upsert(updatedAlarm);
      } catch (e) {
        debugPrint('Failed to reschedule alarm after dismiss: $e');
      }

      if (!mounted) return;

      showSnackBar(context, 'Alarm dismissed');
      context.go('/alarms');
    } finally {
      _isNavigating = false;
    }
  }

  /// Handle back button press from early wake flow.
  /// Re-schedules the snooze alarm if it's still in the future
  /// and restores the snooze state so the alarm shows as in-progress.
  Future<void> _handleBackFromEarlyWake() async {
    final alarm = _cachedAlarm;
    if (alarm == null) {
      _navigateBack();
      return;
    }

    final snoozeTime = alarm.nextTriggerAtLocal;
    final now = DateTime.now();

    // Only re-schedule if snooze time is still in the future
    if (snoozeTime != null && snoozeTime.isAfter(now)) {
      debugPrint(
        '🔔 Re-scheduling snooze alarm for ${alarm.id} at $snoozeTime',
      );

      String soundType;
      String soundUri;
      bool soundLoop;

      final alarmSound = alarm.sound;
      if (alarmSound is SystemRingtone) {
        soundType = 'systemRingtone';
        soundUri = alarmSound.ringtoneId;
        soundLoop = alarmSound.loop;
      } else if (alarmSound is AppAsset) {
        soundType = 'appAsset';
        soundUri = alarmSound.assetPath;
        soundLoop = alarmSound.loop;
      } else if (alarmSound is FileUri) {
        soundType = 'fileUri';
        soundUri = alarmSound.uri;
        soundLoop = alarmSound.loop;
      } else {
        soundType = 'systemRingtone';
        soundUri = 'default';
        soundLoop = true;
      }

      await NativeAlarmService.scheduleAlarm(
        id: alarm.nativeId,
        dateTime: snoozeTime,
        title: alarm.label.isEmpty ? 'WillUp Alarm' : alarm.label,
        soundType: soundType,
        soundUri: soundUri,
        soundLoop: soundLoop,
        extraLoud: alarm.volumeRamp.enabled,
        vibrationEnabled: alarm.vibration.enabled,
      );

      // Restore snooze state so the alarm shows as in-progress
      // This allows clicking it again to enter early wake flow
      final snoozeEndTimeMs = snoozeTime.millisecondsSinceEpoch;
      await NativeAlarmService.setSnoozeActive(
        alarm.id,
        nativeId: alarm.nativeId,
        snoozeEndTimeMs: snoozeEndTimeMs,
      );
      debugPrint(
        '🔔 Restored snooze state for ${alarm.id} until $snoozeTime',
      );
    }

    _navigateBack();
  }

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/alarms');
    }
  }

  Future<Alarm?> _resolveCurrentAlarm() async {
    if (_cachedAlarm != null) {
      return _cachedAlarm;
    }

    _setResolving(true);
    try {
      final alarms = await _loadAlarmsSnapshot();
      if (alarms.isEmpty) return null;

      // If alarmId is provided (e.g., resuming from snooze), use it directly
      if (widget.alarmId != null) {
        final directMatch = alarms
            .where((a) => a.id == widget.alarmId)
            .firstOrNull;
        if (directMatch != null) {
          _cachedAlarm = directMatch;
          return directMatch;
        }
      }

      // Otherwise, resolve via native service or schedule fallback
      final resolved = await ActiveAlarmResolver(alarms).resolve();
      if (resolved != null) {
        _cachedAlarm = resolved;
      }
      return resolved;
    } finally {
      _setResolving(false);
    }
  }

  Future<List<Alarm>> _loadAlarmsSnapshot() async {
    var asyncValue = ref.read(alarmsProvider);
    if (!asyncValue.hasValue || asyncValue.isLoading) {
      try {
        await ref.read(alarmsProvider.notifier).refresh();
        final deadline = DateTime.now().add(_alarmLoadTimeout);
        int attempts = 0;
        const maxAttempts = 40; // 2 seconds / 50ms = 40 attempts

        while (ref.read(alarmsProvider).isLoading &&
            DateTime.now().isBefore(deadline) &&
            attempts < maxAttempts) {
          await Future.delayed(const Duration(milliseconds: 50));
          attempts++;
        }

        if (attempts >= maxAttempts) {
          debugPrint(
            '⚠️ Alarms provider timeout after $attempts attempts (${_alarmLoadTimeout.inSeconds}s)',
          );
        }

        asyncValue = ref.read(alarmsProvider);
      } catch (e, stackTrace) {
        debugPrint('❌ Error loading alarms snapshot: $e');
        debugPrint('Stack trace: $stackTrace');
        // Return current value even if refresh failed
        asyncValue = ref.read(alarmsProvider);
      }
    }

    return asyncValue.value ?? const [];
  }

  Future<void> _synchronizeWithNativeAlarm() async {
    final activeId = await NativeAlarmService.getActiveAlarmId();
    if (!mounted) return;

    final alarms = await _loadAlarmsSnapshot();
    if (alarms.isEmpty) return;

    Alarm? match;

    // If alarmId is provided (e.g., waking up early from snooze), use it directly
    if (widget.alarmId != null) {
      match = alarms.where((a) => a.id == widget.alarmId).firstOrNull;
      if (match != null) {
        // Check if this is an early wake (no active native alarm)
        final isEarlyWake = activeId == -1 || activeId != match.nativeId;

        // Cancel pending snooze alarm when user starts early to prevent
        // the alarm from ringing while they're doing the mission
        // Note: We don't clear nextTriggerAtLocal here - that happens when
        // the mission is completed. This preserves the in-progress status
        // if the user presses back without completing the mission.
        if (isEarlyWake && match.currentSnoozeCount > 0) {
          debugPrint(
            '🔔 Early wake detected for alarm ${match.id}, cancelling pending snooze alarm',
          );
          await NativeAlarmService.cancelAlarm(match.nativeId);
        }

        setState(() {
          _cachedAlarm = match;
          _isEarlyWake = isEarlyWake;
        });
        return;
      }
    }

    // No alarmId provided or not found - fall back to native active alarm
    if (activeId == -1) return;

    for (final alarm in alarms) {
      if (alarm.nativeId == activeId) {
        match = alarm;
        break;
      }
    }

    if (match == null) {
      await _stopAlarmServiceSafely();
      if (!mounted) return;
      showSnackBar(context, 'Alarm ended, returning to alarms.');
      context.go('/alarms');
      return;
    }

    // Always update _cachedAlarm to the currently ringing alarm (from native ID)
    // This ensures we show the correct alarm even if a different one was cached before
    if (_cachedAlarm != match) {
      setState(() {
        _cachedAlarm = match;
        _isEarlyWake = false;
      });
    } else {
      _cachedAlarm = match;
    }
  }

  Future<void> _stopAlarmServiceSafely() async {
    try {
      // Pass the nativeId to ensure we only stop the correct alarm
      final nativeId = _cachedAlarm?.nativeId ??
          (widget.alarmId != null ? AlarmIdUtils.toNativeId(widget.alarmId!) : null);
      await NativeAlarmService.stopAlarmService(alarmId: nativeId);
    } catch (e) {
      debugPrint('Failed to stop alarm service: $e');
    }
  }

  void _setResolving(bool value) {
    if (!mounted) {
      _isResolvingAlarm = value;
      return;
    }
    if (_isResolvingAlarm == value) return;
    setState(() {
      _isResolvingAlarm = value;
    });
  }

  /// Get mission display info (icon, color, label)
  _MissionDisplayInfo _getMissionDisplay(MissionRequirement mission) {
    return mission.when(
      selfie:
          (
            requireMirror,
            successThreshold,
            inactivityTimeoutSeconds,
            skipAfterAttempts,
            disableSkip,
          ) => const _MissionDisplayInfo(
            icon: Icons.camera_alt,
            color: AppColorsNew.missionSelfie,
            label: 'Selfie',
          ),
      shape:
          (
            eligibleShapes,
            passingScore,
            inactivityTimeoutSeconds,
            skipAfterAttempts,
            disableSkip,
          ) => const _MissionDisplayInfo(
            icon: Icons.brush,
            color: AppColorsNew.missionShape,
            label: 'Draw',
          ),
      shake: (targetCount, inactivityTimeoutSeconds, sensitivity) =>
          const _MissionDisplayInfo(
            icon: Icons.vibration,
            color: AppColorsNew.missionShake,
            label: 'Shake',
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Watch alarms provider to trigger rebuilds when alarms change
    ref.watch(alarmsProvider);

    // If _cachedAlarm is null and we're not already resolving, trigger re-sync
    // This handles the case where a new alarm triggers while screen is showing
    if (_cachedAlarm == null && !_isResolvingAlarm) {
      // Schedule re-sync after this frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _cachedAlarm == null && !_isResolvingAlarm) {
          _synchronizeWithNativeAlarm();
        }
      });
    }

    // Use _cachedAlarm for display - it's the source of truth after sync
    final displayAlarm = _cachedAlarm;
    final missions = displayAlarm?.missions ?? [];
    final hasMissions = missions.isNotEmpty;
    final missionButtonLabel = hasMissions ? 'START MISSION' : 'DISMISS ALARM';

    final snoozeEnabled = displayAlarm?.snooze.enabled ?? false;
    final snoozeInterval = displayAlarm?.snooze.intervalMinutes ?? 5;
    final canSnooze = displayAlarm == null
        ? false
        : (displayAlarm.snooze.maxCount - displayAlarm.currentSnoozeCount) > 0;

    return PopScope(
      canPop: false, // Disable back button - must take action
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColorsNew.lightBg, AppColorsNew.lightTeal],
              stops: [0.3, 1.0],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppTokens.s6),
              child: Column(
                children: [
                  // Back button row (only visible when waking up early from snooze)
                  SizedBox(
                    height: AppTokens.s12,
                    child: _isEarlyWake
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              onPressed: _handleBackFromEarlyWake,
                              icon: Icon(
                                Icons.arrow_back,
                                color: AppColorsNew.lightForegroundLight,
                              ),
                            ),
                          )
                        : null,
                  ),

                  // Tagline
                  Text(
                    'RISE AND CONQUER',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColorsNew.lightForegroundMuted,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 2.5,
                    ),
                  ),

                  const Spacer(flex: 1),

                  // Large centered time
                  Text(
                    _timeText,
                    style: TextStyle(
                      color: AppColorsNew.lightForeground,
                      fontSize:
                          96, // Extra large display (2x fontDisplay for alarm emphasis)
                      fontWeight: FontWeight.w300,
                      letterSpacing: -2,
                      height: 1.0,
                    ),
                  ),
                  SizedBox(height: AppTokens.s2),

                  // Date below time
                  Text(
                    _dateText,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColorsNew.lightForegroundLight,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  const Spacer(flex: 2),

                  // Upcoming Missions section (only if missions exist)
                  if (hasMissions) ...[
                    Text(
                      'UPCOMING MISSIONS',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColorsNew.lightForegroundMuted,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.5,
                      ),
                    ),
                    SizedBox(height: AppTokens.s4),

                    // Mission cards row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: missions.map((mission) {
                        final display = _getMissionDisplay(mission);
                        return Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppTokens.s2,
                          ),
                          child: _MissionCardLight(
                            icon: display.icon,
                            label: display.label,
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: AppTokens.s8),
                  ],

                  const Spacer(flex: 1),

                  // Start Mission button (full width, brand color, consistent radius)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isResolvingAlarm
                          ? null
                          : hasMissions
                          ? _goToMissions
                          : _dismissAlarmWithoutMissions,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: AppColorsNew.lightForeground,
                        disabledBackgroundColor: theme.colorScheme.primary
                            .withValues(alpha: 0.5),
                        padding: EdgeInsets.symmetric(vertical: AppTokens.s4),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppTokens.radiusCard,
                        ),
                        elevation: 0,
                      ),
                      child: _isResolvingAlarm
                          ? SizedBox(
                              width: AppTokens.iconLg,
                              height: AppTokens.iconLg,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColorsNew.lightForeground,
                              ),
                            )
                          : Text(
                              missionButtonLabel,
                              style: TextStyle(
                                fontSize: AppTokens.fontLg,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                    ),
                  ),

                  SizedBox(height: AppTokens.s4),

                  // Snooze text button (only if enabled, can snooze, and not early wake)
                  if (snoozeEnabled && canSnooze && !_isEarlyWake)
                    TextButton(
                      onPressed: _snooze,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColorsNew.lightForegroundLight,
                        padding: EdgeInsets.symmetric(
                          horizontal: AppTokens.s4,
                          vertical: AppTokens.s3,
                        ),
                      ),
                      child: Text(
                        'SNOOZE $snoozeInterval:00',
                        style: TextStyle(
                          fontSize: AppTokens.fontBase,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1,
                        ),
                      ),
                    )
                  else if (!hasMissions)
                    // Show nothing if no missions and no snooze
                    const SizedBox.shrink()
                  else
                    // Placeholder to maintain layout when snooze is hidden
                    SizedBox(height: AppTokens.s8),

                  SizedBox(height: AppTokens.s6),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mission display info helper class
class _MissionDisplayInfo {
  const _MissionDisplayInfo({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;
}

/// Mission card widget for light background (alarm ringing screen)
class _MissionCardLight extends StatelessWidget {
  const _MissionCardLight({required this.icon, required this.label});

  final IconData icon;
  final String label;

  // Card size: 72px
  static const double _cardSize = 72.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: _cardSize,
          height: _cardSize,
          decoration: BoxDecoration(
            color: AppColorsNew.lightSurface,
            borderRadius: AppTokens.radiusCard,
            border: Border.all(
              color: AppColorsNew.lightBorder,
              width: AppTokens.borderWidth,
            ),
          ),
          child: Icon(
            icon,
            size: AppTokens.iconXl,
            color: AppColorsNew.lightForegroundLight,
          ),
        ),
        SizedBox(height: AppTokens.s2),
        Text(
          label,
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.lightForegroundLight,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
