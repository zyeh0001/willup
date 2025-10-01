import 'package:go_router/go_router.dart';
import 'package:willup/features/alarm/presentation/alarm_screen.dart';
import 'package:willup/features/alarm/presentation/alarm_ringing_screen.dart';
import 'package:willup/features/missions/missions_screen.dart';
import 'package:willup/features/pre_sleep/pre_sleep_screen.dart';
import 'package:willup/features/study_mode/study_mode_screen.dart';
import 'package:willup/features/settings/settings_screen.dart';
import 'package:willup/shared/widgets/home_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/alarm',
      builder: (context, state) => const AlarmScreen(),
    ),
    GoRoute(
      path: '/alarm-ringing',
      builder: (context, state) => const AlarmRingingScreen(),
    ),
    GoRoute(
      path: '/missions',
      builder: (context, state) => const MissionsScreen(),
    ),
    GoRoute(
      path: '/pre-sleep',
      builder: (context, state) => const PreSleepScreen(),
    ),
    GoRoute(
      path: '/study-mode',
      builder: (context, state) => const StudyModeScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
);
