import 'package:go_router/go_router.dart';
import 'package:willup/features/alarm/presentation/alarm_ringing_screen.dart';
import 'package:willup/features/alarm/presentation/alarm_screen.dart';
import 'package:willup/features/missions/missions_screen.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/presentation/mode_schedule_screen.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';
import 'package:willup/features/modes/presentation/modes_page.dart';
import 'package:willup/features/pre_sleep/pre_sleep_screen.dart';
import 'package:willup/features/settings/settings_screen.dart';
import 'package:willup/features/study_mode/study_mode_screen.dart';
import 'package:willup/shared/widgets/home_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/alarm', builder: (context, state) => const AlarmScreen()),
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
      path: '/modes',
      builder: (context, state) => const ModesPage(),
      routes: [
        GoRoute(
          path: 'edit',
          builder: (context, state) {
            final args = state.extra as ModeSettingScreenArgs;
            return ModeSettingScreen(args: args);
          },
        ),
        GoRoute(
          path: 'schedule',
          builder: (context, state) {
            final args = state.extra as ModeScheduleScreenArgs;
            return ModeScheduleScreen(args: args);
          },
        ),
        GoRoute(
          path: 'session',
          builder: (context, state) {
            final mode = state.extra as Mode;
            return ModeSessionScreen(mode: mode);
          },
        ),
      ],
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
);
