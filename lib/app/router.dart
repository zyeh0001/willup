import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/features/alarm/presentation/alarm_ringing_screen.dart';
import 'package:willup/features/alarm/presentation/alarms_page.dart';
import 'package:willup/features/alarm/presentation/create_edit_alarm_screen.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/missions_screen.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/presentation/mode_schedule_screen.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';
import 'package:willup/features/modes/presentation/modes_page.dart';
import 'package:willup/features/settings/settings_screen.dart';
import 'package:willup/shared/widgets/home_screen.dart';

GoRouter createRouter(WidgetRef ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/alarms',
        builder: (context, state) => const AlarmsPage(),
        routes: [
          GoRoute(
            path: 'create',
            builder: (context, state) =>
                const CreateEditAlarmScreen(alarm: null),
          ),
          GoRoute(
            path: 'edit/:id',
            builder: (context, state) {
              final alarmId = state.pathParameters['id']!;
              // Fetch alarm from provider
              final alarmsAsync = ref.read(alarmsProvider);
              final alarm = alarmsAsync.maybeWhen(
                data: (alarms) => alarms.firstWhere(
                  (a) => a.id == alarmId,
                  orElse: () => throw Exception('Alarm not found'),
                ),
                orElse: () => null,
              );
              return CreateEditAlarmScreen(alarm: alarm);
            },
          ),
        ],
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
}
