import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/services/mission_orchestrator.dart';

class AlarmRingingScreen extends ConsumerStatefulWidget {
  const AlarmRingingScreen({super.key});

  @override
  ConsumerState<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends ConsumerState<AlarmRingingScreen> {
  late String _selectedQuote;
  late String _currentTime;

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
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
  }

  // Dismiss method removed - users MUST complete missions to stop alarm
  // This enforces the mission-based alarm flow

  void _goToMissions() {
    // Get the currently ringing alarm and navigate to its first mission
    final alarmsAsync = ref.read(alarmsProvider);
    alarmsAsync.whenData((alarms) {
      final now = DateTime.now();
      final ringingAlarm = alarms.where((alarm) {
        if (!alarm.enabled) return false;
        if (alarm.nextTriggerAtLocal == null) return false;
        return alarm.nextTriggerAtLocal!.isBefore(now);
      }).firstOrNull;

      if (ringingAlarm != null && ringingAlarm.missions.isNotEmpty) {
        final orchestrator = MissionOrchestrator();
        final firstMission = ringingAlarm.missions.first;
        final missionRoute = orchestrator.getMissionExecutionRoute(
          firstMission,
        );

        // Navigate to first mission execution screen with full mission context
        context.go(
          missionRoute,
          extra: {
            'alarmId': ringingAlarm.id,
            'missionRequirement': firstMission,
            'missions':
                ringingAlarm.missions, // Full mission list for progression
            'missionIndex': 0, // Starting with first mission
            'totalMissions':
                ringingAlarm.missions.length, // For progress indicator
          },
        );
      } else {
        // No missions configured - fallback to missions list
        context.go('/missions');
      }
    });
  }

  Future<void> _snooze() async {
    // Get alarms to find the active one
    final alarmsAsync = ref.read(alarmsProvider);
    await alarmsAsync.when(
      data: (alarms) async {
        // Find the alarm that's currently ringing (enabled alarms with nextTrigger in past)
        final now = DateTime.now();
        final ringingAlarm = alarms.where((alarm) {
          if (!alarm.enabled) return false;
          if (alarm.nextTriggerAtLocal == null) return false;
          return alarm.nextTriggerAtLocal!.isBefore(now);
        }).firstOrNull;

        if (ringingAlarm != null && ringingAlarm.snooze.enabled) {
          final snoozeIntervalMinutes = ringingAlarm.snooze.intervalMinutes;
          final alarmId = ringingAlarm.id;
          final alarmLabel = ringingAlarm.label;
          final alarmSound = ringingAlarm.sound;
          final extraLoud = ringingAlarm.volumeRamp.enabled;
          final vibrationEnabled = ringingAlarm.vibration.enabled;

          // Stop the alarm service immediately (stops sound and vibration)
          await NativeAlarmService.stopAlarmService();

          // Navigate to home immediately (prevents visual glitch)
          if (!mounted) return;
          context.go('/');

          // Show snackbar confirmation
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Snoozed for $snoozeIntervalMinutes minutes'),
                duration: const Duration(seconds: 2),
              ),
            );
          }

          // Handle database updates and scheduling in background
          final snoozeTime = DateTime.now().add(
            Duration(minutes: snoozeIntervalMinutes),
          );

          // Check and increment snooze count
          final canSnooze = await ref
              .read(alarmsProvider.notifier)
              .incrementSnoozeCount(alarmId, snoozeTime);

          if (!canSnooze) {
            // Max snooze count reached - shouldn't happen as button is hidden
            return;
          }

          // Extract alarm sound configuration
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

          // Schedule snooze with full alarm configuration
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
        }
      },
      loading: () {},
      error: (_, _) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Get snooze configuration from alarms
    final alarmsAsync = ref.watch(alarmsProvider);
    final snoozeData = alarmsAsync.maybeWhen(
      data: (alarms) {
        final now = DateTime.now();
        final ringingAlarm = alarms.where((alarm) {
          if (!alarm.enabled) return false;
          if (alarm.nextTriggerAtLocal == null) return false;
          return alarm.nextTriggerAtLocal!.isBefore(now);
        }).firstOrNull;

        if (ringingAlarm == null || !ringingAlarm.snooze.enabled) {
          return {'enabled': false, 'canSnooze': false};
        }

        final remaining =
            ringingAlarm.snooze.maxCount - ringingAlarm.currentSnoozeCount;
        return {'enabled': true, 'canSnooze': remaining > 0};
      },
      orElse: () => {'enabled': false, 'canSnooze': false},
    );

    final snoozeEnabled = snoozeData['enabled'] as bool;
    final canSnooze = snoozeData['canSnooze'] as bool;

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
                            color: colorScheme.primary.withValues(alpha: 0.2),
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
                      color: colorScheme.onSurface.withValues(alpha: 0.85),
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
                            color: colorScheme.onSurface.withValues(alpha: 0.8),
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
                      const Text('☁️', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Text(
                        '21°C', // TODO: Get actual weather data
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.6),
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
                        child: ElevatedButton.icon(
                          onPressed: _goToMissions,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(
                              0xFF22946E,
                            ), // AppColors.success
                            foregroundColor:
                                Colors.white, // AppColors.onSuccess
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          label: const Text('Start Mission'),
                        ),
                      ),

                      // Snooze Button (only if enabled and not max count)
                      if (snoozeEnabled && canSnooze) ...[
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _snooze,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF575757),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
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
        ),
      ),
    );
  }
}
