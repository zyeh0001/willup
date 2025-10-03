import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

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

                  // Start Missions button (ONLY action - no dismiss allowed)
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
                  const SizedBox(height: 24),

                  // Info text - missions are required
                  const Text(
                    'Complete missions to stop alarm',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Volume keys disabled indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.volume_off,
                        size: 16,
                        color: Colors.white38,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Volume keys disabled',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                      ),
                    ],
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
