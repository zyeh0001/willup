import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/alarm/services/active_alarm_resolver.dart';
import 'package:willup/features/missions/services/mission_orchestrator.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

class AlarmRingingScreen extends ConsumerStatefulWidget {
  const AlarmRingingScreen({super.key});

  @override
  ConsumerState<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends ConsumerState<AlarmRingingScreen> {
  late String _selectedQuote;
  late String _currentTime;
  Alarm? _cachedAlarm;
  bool _isResolvingAlarm = false;
  bool _isNavigating = false;

  static const _alarmLoadTimeout = Duration(seconds: 2);

  static const List<String> _funnyQuotes = [
    "Coffee's waiting. Don't make it sad.",
    "You snooze, you lose. Literally.",
    "Your bed called — it said you're clingy.",
    "Rise and grind… or rise and whine. Your call.",
    "Alarmy who? WillUp's got you.",
    "Even your cat is judging you right now.",
    "Achievement locked: Wake Up on Time.",
    "Error 404: Motivation not found.",
    "Rise.exe has stopped responding. Restart manually.",
    "The early bird gets the worm. You're late for lunch.",
    "Discipline loading… please wait.",
    "Mission control here — we've got liftoff problems.",
    "Train your will. Own your morning.",
    "No more someday. Today's the day.",
    "Wake up and level up.",
    "Your dog's already had breakfast twice.",
    "AFK too long. Penalty incoming.",
    "If success had a smell, it wouldn't be your pillow.",
    "You said 'five more minutes' an hour ago.",
    "Keep sleeping. See where that gets you.",
  ];

  @override
  void initState() {
    super.initState();

    // Prevent device from going back to sleep
    WakelockPlus.enable();

    // Select random quote
    _selectedQuote = _funnyQuotes[Random().nextInt(_funnyQuotes.length)];

    // Get current time (format as HH:mm AM/PM)
    final now = DateTime.now();
    final hour = now.hour;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    _currentTime =
        '${displayHour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} $period';

    // Note: Alarm sound is now managed by AlarmForegroundService (native)
    // It starts automatically when the alarm triggers, no need to call playAlarm()

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _synchronizeWithNativeAlarm();
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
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
        },
      );
    } finally {
      if (mounted) {
        _isNavigating = false;
      }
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

      final snoozeTime = DateTime.now().add(
        Duration(minutes: snoozeIntervalMinutes),
      );

      final canSnooze = await ref
          .read(alarmsProvider.notifier)
          .incrementSnoozeCount(alarmId, snoozeTime);

      if (!canSnooze) {
        return;
      }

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
        id: alarmId.hashCode,
        dateTime: snoozeTime,
        title: alarmLabel.isEmpty ? 'WillUp Alarm' : alarmLabel,
        soundType: soundType,
        soundUri: soundUri,
        soundLoop: soundLoop,
        extraLoud: extraLoud,
        vibrationEnabled: vibrationEnabled,
      );
    } finally {
      if (mounted) {
        _isNavigating = false;
      }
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

      final updatedAlarm = alarm.copyWith(currentSnoozeCount: 0);
      try {
        await ref.read(alarmsProvider.notifier).upsert(updatedAlarm);
      } catch (e) {
        debugPrint('Failed to reschedule alarm after dismiss: $e');
      }

      if (!mounted) return;

      showSnackBar(context, 'Alarm dismissed');
      context.go('/alarms');
    } finally {
      if (mounted) {
        _isNavigating = false;
      }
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
    if (!mounted || activeId == -1) return;

    final alarms = await _loadAlarmsSnapshot();
    if (alarms.isEmpty) return;

    Alarm? match;
    for (final alarm in alarms) {
      if (alarm.id.hashCode == activeId) {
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

    _cachedAlarm ??= match;
  }

  Future<void> _stopAlarmServiceSafely() async {
    try {
      await NativeAlarmService.stopAlarmService();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Get snooze configuration from alarms
    final alarmsAsync = ref.watch(alarmsProvider);
    final alarms = alarmsAsync.maybeWhen(
      data: (alarms) => alarms,
      orElse: () => const <Alarm>[],
    );
    final fallbackAlarm = alarms.isEmpty
        ? null
        : ActiveAlarmResolver(alarms).resolveByScheduleOnly();
    final displayAlarm = _cachedAlarm ?? fallbackAlarm;
    final hasMissions = displayAlarm?.missions.isNotEmpty ?? false;
    final missionButtonLabel = hasMissions ? 'Start Mission' : 'Dismiss Alarm';

    final snoozeEnabled = fallbackAlarm?.snooze.enabled ?? false;
    final canSnooze = fallbackAlarm == null
        ? false
        : (fallbackAlarm.snooze.maxCount - fallbackAlarm.currentSnoozeCount) >
              0;

    return PopScope(
      canPop: false, // Disable back button - must take action
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colorScheme.surface, // Dark background
                colorScheme.primary, // Tiffany theme color
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 32.0,
                vertical: 24.0,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const SizedBox(height: 20),

                            // Alarm Ringing Icon - Animated
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: const Duration(milliseconds: 800),
                              builder: (context, value, child) {
                                return Transform.scale(
                                  scale: 0.8 + (value * 0.2),
                                  child: Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: colorScheme.primary.withValues(
                                        alpha: 0.2,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.alarm,
                                      size: 64,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 32),

                            // Funny / Motivational Quote - Larger and more prominent
                            Text(
                              _selectedQuote,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.85,
                                ),
                                fontSize: 22,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                              ),
                            ),

                            const Spacer(flex: 2),

                            // Current Time - Large and centered with smaller AM/PM
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _currentTime.substring(
                                    0,
                                    _currentTime.length - 3,
                                  ), // Time without AM/PM
                                  style: theme.textTheme.displayLarge?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontSize: 96,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2,
                                    height: 1.0,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    _currentTime.substring(
                                      _currentTime.length - 2,
                                    ), // AM/PM
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: colorScheme.onSurface.withValues(
                                        alpha: 0.8,
                                      ),
                                      fontSize: 24,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Weather - Small icon and temperature
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  '☁️',
                                  style: TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '21°C', // TODO: Get actual weather data
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurface.withValues(
                                      alpha: 0.6,
                                    ),
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),

                            const Spacer(flex: 2),

                            // Action Buttons - Mission and optional Snooze
                            Row(
                              children: [
                                // Mission Button (Success color)
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _isResolvingAlarm
                                        ? null
                                        : hasMissions
                                        ? _goToMissions
                                        : _dismissAlarmWithoutMissions,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(
                                        0xFF22946E,
                                      ), // AppColors.success
                                      foregroundColor:
                                          Colors.white, // AppColors.onSuccess
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    child: _isResolvingAlarm
                                        ? const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              ),
                                              SizedBox(width: 12),
                                              Text('Loading...'),
                                            ],
                                          )
                                        : Text(missionButtonLabel),
                                  ),
                                ),

                                // Snooze Button (only if enabled and not max count)
                                if (snoozeEnabled && canSnooze) ...[
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _snooze,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF575757,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      label: const Text('Snooze'),
                                    ),
                                  ),
                                ],
                              ],
                            ),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
