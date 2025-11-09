import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/features/alarm/presentation/alarm_ringing_screen.dart';
import 'package:willup/features/alarm/presentation/alarms_page.dart';
import 'package:willup/features/alarm/presentation/create_edit_alarm_screen.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/presentation/missions_page.dart';
import 'package:willup/features/missions/presentation/selfie_execution_screen.dart';
import 'package:willup/features/missions/presentation/shake_execution_screen.dart';
import 'package:willup/features/missions/presentation/mission_success_screen.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/presentation/app_blocker/app_blocker_picker_screen.dart';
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
        builder: (context, state) {
          final selectionMode = state.uri.queryParameters['selection'] == 'true';
          return MissionsPage(selectionMode: selectionMode);
        },
        routes: [
          GoRoute(
            path: 'execute',
            builder: (context, state) {
              final extra = state.extra;
              if (extra is! Map<String, dynamic>) {
                return const Scaffold(
                  body: Center(child: Text('Invalid mission configuration')),
                );
              }

              final alarmId = extra['alarmId'] as String;
              final missionRequirement = extra['missionRequirement'] as MissionRequirement;
              final missions = extra['missions'] as List<dynamic>?; // Optional mission list for multi-mission progression
              final missionIndex = extra['missionIndex'] as int?; // Current mission index (0-based)
              final totalMissions = extra['totalMissions'] as int?; // Total mission count for progress display

              // Route to appropriate mission execution screen based on type
              // All mission types support multi-mission progression via missions/missionIndex/totalMissions params
              if (missionRequirement is SelfieMission) {
                return SelfieExecutionScreen(
                  alarmId: alarmId,
                  requireMirror: missionRequirement.requireMirror,
                  missions: missions,
                  missionIndex: missionIndex,
                  totalMissions: totalMissions,
                );
              } else if (missionRequirement is VoiceMission) {
                // TODO: Phase 2 - Implement VoiceExecutionScreen with same multi-mission params
                return const Scaffold(
                  body: Center(child: Text('Voice mission not yet implemented')),
                );
              } else if (missionRequirement is ShakeMission) {
                return ShakeExecutionScreen(
                  alarmId: alarmId,
                  targetCount: missionRequirement.targetCount,
                  sensitivity: missionRequirement.sensitivity,
                );
              }

              // Fallback for unknown mission types
              return const Scaffold(
                body: Center(child: Text('Unknown mission type')),
              );
            },
          ),
          // Preview route for testing missions without alarm context
          GoRoute(
            path: 'preview',
            builder: (context, state) {
              final extra = state.extra;
              if (extra is! Map<String, dynamic>) {
                return const Scaffold(
                  body: Center(child: Text('Invalid mission configuration')),
                );
              }

              final missionRequirement = extra['missionRequirement'] as MissionRequirement;

              // Route to appropriate mission execution screen in preview mode
              if (missionRequirement is SelfieMission) {
                return SelfieExecutionScreen(
                  alarmId: 'preview', // Special ID for preview mode
                  requireMirror: missionRequirement.requireMirror,
                  previewMode: true,
                );
              } else if (missionRequirement is VoiceMission) {
                // TODO: Phase 2 - Implement VoiceExecutionScreen with preview mode support
                return const Scaffold(
                  body: Center(child: Text('Voice mission preview not yet implemented')),
                );
              } else if (missionRequirement is ShakeMission) {
                return ShakeExecutionScreen(
                  alarmId: 'preview', // Special ID for preview mode
                  targetCount: missionRequirement.targetCount,
                  sensitivity: missionRequirement.sensitivity,
                  previewMode: true,
                );
              }

              // Fallback for unknown mission types
              return const Scaffold(
                body: Center(child: Text('Unknown mission type')),
              );
            },
          ),
          GoRoute(
            path: 'success',
            builder: (context, state) {
              final alarmId = state.uri.queryParameters['alarmId'] ?? '';
              final previewMode = state.uri.queryParameters['previewMode'] == 'true';
              return MissionSuccessScreen(
                alarmId: alarmId,
                previewMode: previewMode,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/modes',
        builder: (context, state) => const ModesPage(),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) {
              final extra = state.extra;
              if (extra is! ModeSettingScreenArgs) {
                return const _MissingModeScreen();
              }
              return ModeSettingScreen(args: extra);
            },
          ),
          GoRoute(
            path: 'schedule',
            builder: (context, state) {
              final extra = state.extra;
              if (extra is! ModeScheduleScreenArgs) {
                return const _MissingModeScreen();
              }
              return ModeScheduleScreen(args: extra);
            },
          ),
          GoRoute(
            path: 'session',
            builder: (context, state) {
              final dynamic extra = state.extra;
              Mode? mode;
              ModeSessionEntry entry = ModeSessionEntry.quickStart;
              String? modeId;

              if (extra is ModeSessionRouteArgs) {
                mode = extra.mode;
                modeId = extra.modeId;
                entry = extra.entry;
              } else if (extra is Mode) {
                mode = extra;
              } else if (extra is String && extra.isNotEmpty) {
                modeId = extra;
              }

              final String? querySource = state.uri.queryParameters['source'];
              entry = _parseSessionEntry(querySource) ?? entry;

              final String? queryModeId = state.uri.queryParameters['modeId'];
              modeId ??= queryModeId;
              if (mode == null && modeId != null && modeId.isNotEmpty) {
                mode = ModesRepository.instance.getById(modeId);
              }
              return ModeSessionScreen(mode: mode, entry: entry);
            },
          ),
          GoRoute(
            path: 'app-blocker',
            builder: (context, state) {
              final args = state.extra as AppBlockerPickerArgs;
              return AppBlockerPickerScreen(args: args);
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

ModeSessionEntry? _parseSessionEntry(String? source) {
  switch (source) {
    case 'intercept':
      return ModeSessionEntry.intercept;
    case 'resume':
      return ModeSessionEntry.resume;
    case 'quick':
      return ModeSessionEntry.quickStart;
    default:
      return null;
  }
}

class _MissingModeScreen extends StatelessWidget {
  const _MissingModeScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mode Session')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'We can\'t find that mode right now. Start the session again to continue.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
