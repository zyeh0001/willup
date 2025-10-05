import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class AlarmRingingScreen extends StatefulWidget {
  const AlarmRingingScreen({super.key});

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen> {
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
    _currentTime = '${displayHour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} $period';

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
    // Navigate to missions - alarm keeps playing until missions are complete
    context.go('/missions');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // TODO: Get snooze enabled from alarm configuration
    final bool snoozeEnabled = false; // Placeholder - will be passed from alarm data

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
              padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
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
                        _currentTime.substring(0, _currentTime.length - 3), // Time without AM/PM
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
                          _currentTime.substring(_currentTime.length - 2), // AM/PM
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
                      const Text(
                        '☁️',
                        style: TextStyle(fontSize: 20),
                      ),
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
                            backgroundColor: const Color(0xFF22946E), // AppColors.success
                            foregroundColor: Colors.white, // AppColors.onSuccess
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 28),
                          label: const Text(
                            'Start Mission',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                      // Snooze Button (only if enabled)
                      if (snoozeEnabled) ...[
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              // TODO: Implement snooze logic
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF575757), // AppColors.surfaceA40
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 2,
                            ),
                            icon: const Icon(Icons.snooze, size: 28),
                            label: const Text(
                              'Snooze',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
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
