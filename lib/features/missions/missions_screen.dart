import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/core/services/alarm_sound_service.dart';
import 'package:willup/core/services/vibration_service.dart';

class MissionsScreen extends StatefulWidget {
  const MissionsScreen({super.key});

  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  bool _missionCompleted = false;

  @override
  void initState() {
    super.initState();
    // Note: Alarm sound is managed by AlarmRingingScreen
    // This screen is for completing missions after alarm is acknowledged
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _finishMission() async {
    // Mission completed - stop the alarm sound, vibration, and return to home
    await AlarmSoundService().stopAlarm();
    await VibrationService.stopVibration();

    if (mounted) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Disable back button - must complete mission
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Good Morning!",
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Complete your missions to stop the alarm.",
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                // Mission completion indicator
                if (_missionCompleted)
                  const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 100,
                  )
                else
                  const Icon(
                    Icons.alarm,
                    color: Colors.red,
                    size: 100,
                  ),
                const SizedBox(height: 40),
                // Stub button to simulate mission completion
                if (!_missionCompleted)
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _missionCompleted = true;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 20,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('Complete Mission'),
                  )
                else
                  ElevatedButton(
                    onPressed: _finishMission,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 20,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('Finish & Stop Alarm'),
                  ),
                const SizedBox(height: 24),
                if (!_missionCompleted)
                  const Text(
                    "Alarm is ringing...",
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
