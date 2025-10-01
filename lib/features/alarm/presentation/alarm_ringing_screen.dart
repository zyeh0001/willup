import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/core/services/alarm_sound_service.dart';
import 'package:willup/core/services/vibration_service.dart';

class AlarmRingingScreen extends StatefulWidget {
  const AlarmRingingScreen({super.key});

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen> {
  @override
  void initState() {
    super.initState();

    // Prevent device from going back to sleep
    WakelockPlus.enable();

    // Start alarm sound immediately when this screen loads
    AlarmSoundService().playAlarm();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
  }

  Future<void> _dismissAlarm() async {
    // Stop the alarm sound, vibration, and return to home
    await AlarmSoundService().stopAlarm();
    await VibrationService.stopVibration();
    if (mounted) {
      context.go('/');
    }
  }

  void _goToMissions() {
    // Navigate to missions - alarm keeps playing until missions are complete
    context.go('/missions');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Disable back button - must take action
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Alarm icon with animation
                  TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 500),
                    builder: (context, double value, child) {
                      return Transform.scale(
                        scale: 0.8 + (value * 0.2),
                        child: const Icon(
                          Icons.alarm,
                          size: 120,
                          color: Colors.red,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 40),

                  // Alarm title
                  Text(
                    'ALARM!',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Current time
                  Text(
                    TimeOfDay.now().format(context),
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Status text
                  const Text(
                    'Time to wake up!',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 60),

                  // Go to Missions button (primary action)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _goToMissions,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.yellow,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        textStyle: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('Start Missions'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Dismiss button (secondary action)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _dismissAlarm,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        textStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      child: const Text('Dismiss'),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Ringing indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Alarm ringing...',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
