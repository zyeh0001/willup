import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/widgets/scaffold_with_nav_bar.dart';
import 'package:willup/features/alarm/presentation/alarm_ringing_screen.dart';
import 'package:willup/features/alarm/presentation/alarms_page.dart';
import 'package:willup/features/alarm/presentation/create_edit_alarm_screen.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/presentation/missions_page.dart';
import 'package:willup/features/missions/presentation/selfie_execution_screen.dart';
import 'package:willup/features/missions/presentation/shake_execution_screen.dart';
import 'package:willup/features/missions/presentation/shape_execution_screen.dart';
import 'package:willup/features/missions/presentation/mission_success_screen.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/presentation/mode_start_confirmation_screen.dart';
import 'package:willup/features/modes/presentation/app_blocker/app_blocker_picker_screen.dart';
import 'package:willup/features/modes/presentation/mode_schedule_screen.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';
import 'package:willup/features/modes/presentation/modes_page.dart';
import 'package:willup/features/settings/settings_screen.dart';
import 'package:willup/features/settings/send_feedback_screen.dart';
import 'package:willup/features/onboarding/presentation/onboarding_screen.dart';
import 'package:willup/features/onboarding/providers/onboarding_provider.dart';

GoRouter createRouter(WidgetRef ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/alarms', // Start with Alarms page
    redirect: (context, state) {
      final hasCompletedOnboarding = ref.read(onboardingCompletedProvider);
      final isOnboardingRoute = state.matchedLocation == '/onboarding';

      // First launch: redirect to onboarding
      if (!hasCompletedOnboarding && !isOnboardingRoute) {
        return '/onboarding';
      }

      // Already completed: redirect away from onboarding
      if (hasCompletedOnboarding && isOnboardingRoute) {
        return '/alarms';
      }

      return null; // No redirect
    },
    routes: [
      // Onboarding (full-screen, no bottom navigation)
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      // Bottom Navigation Shell (Alarms, Missions, Modes, Settings)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          // Branch 1: Alarms
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/alarms',
                builder: (context, state) => const AlarmsPage(),
                routes: [
                  GoRoute(
                    path: 'create',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        const CreateEditAlarmScreen(alarm: null),
                  ),
                  GoRoute(
                    path: 'edit/:id',
                    parentNavigatorKey: rootNavigatorKey,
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
            ],
          ),
          // Branch 2: Missions
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/missions',
                builder: (context, state) {
                  final selectionMode =
                      state.uri.queryParameters['selection'] == 'true';
                  MissionRequirement? initialMission;
                  final extra = state.extra;
                  if (extra is Map<String, dynamic>) {
                    final candidate = extra['initialMission'];
                    if (candidate is MissionRequirement) {
                      initialMission = candidate;
                    }
                  }
                  return MissionsPage(
                    selectionMode: selectionMode,
                    initialMission: initialMission,
                  );
                },
              ),
            ],
          ),
          // Branch 3: Modes
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/modes',
                builder: (context, state) => const ModesPage(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootNavigatorKey,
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
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final extra = state.extra;
                      if (extra is! ModeScheduleScreenArgs) {
                        return const _MissingModeScreen();
                      }
                      return ModeScheduleScreen(args: extra);
                    },
                  ),
                  GoRoute(
                    path: 'app-blocker',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final args = state.extra as AppBlockerPickerArgs;
                      return AppBlockerPickerScreen(args: args);
                    },
                  ),
                ],
              ),
            ],
          ),
          // Branch 4: Settings
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'feedback',
                    builder: (context, state) => const SendFeedbackScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Full-screen routes (no bottom navigation)
      GoRoute(
        path: '/alarm-ringing',
        builder: (context, state) {
          final alarmId = state.uri.queryParameters['alarmId'];
          return AlarmRingingScreen(alarmId: alarmId);
        },
      ),
      // Mission execution routes (full-screen, no bottom nav)
      GoRoute(
        path: '/missions/execute',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: false),
      ),
      GoRoute(
        path: '/missions/execute/selfie',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: false),
      ),
      GoRoute(
        path: '/missions/execute/selfie-mirror',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: false),
      ),
      GoRoute(
        path: '/missions/execute/shake',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: false),
      ),
      GoRoute(
        path: '/missions/execute/shape',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: false),
      ),
      // Mission preview routes for testing (full-screen, no bottom nav)
      GoRoute(
        path: '/missions/preview',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: true),
      ),
      GoRoute(
        path: '/missions/preview/selfie',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: true),
      ),
      GoRoute(
        path: '/missions/preview/shake',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: true),
      ),
      GoRoute(
        path: '/missions/preview/shape',
        builder: (context, state) =>
            _buildMissionExecutionScreen(context, state, previewMode: true),
      ),
      GoRoute(
        path: '/missions/success',
        builder: (context, state) {
          final alarmId = state.uri.queryParameters['alarmId'] ?? '';
          final previewMode =
              state.uri.queryParameters['previewMode'] == 'true';
          final isEarlyWake =
              state.uri.queryParameters['isEarlyWake'] == 'true';
          return MissionSuccessScreen(
            alarmId: alarmId,
            previewMode: previewMode,
            isEarlyWake: isEarlyWake,
          );
        },
      ),
      GoRoute(
        path: '/modes/confirm-start',
        builder: (context, state) {
          final modeId = state.uri.queryParameters['modeId'];
          final autoStart = state.uri.queryParameters['autoStart'] == 'true';
          final conflict = _parseConflictType(
            state.uri.queryParameters['conflict'],
          );
          final activeModeId = state.uri.queryParameters['activeModeId'];
          final skipOnly = state.uri.queryParameters['skipOnly'] == 'true';
          return ModeStartConfirmationScreen(
            modeId: modeId,
            autoStart: autoStart,
            conflict: conflict,
            activeModeId: activeModeId,
            skipOnly: skipOnly,
          );
        },
      ),
      GoRoute(
        path: '/modes/session',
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

ModeConflictType _parseConflictType(String? raw) {
  switch (raw) {
    case 'strict':
      return ModeConflictType.strict;
    case 'nonStrict':
      return ModeConflictType.nonStrict;
    default:
      return ModeConflictType.none;
  }
}

Widget _buildMissionExecutionScreen(
  BuildContext context,
  GoRouterState state, {
  required bool previewMode,
}) {
  final extra = state.extra;
  if (extra is! Map<String, dynamic>) {
    return const Scaffold(
      body: Center(child: Text('Invalid mission configuration')),
    );
  }

  final missionRequirement = extra['missionRequirement'] as MissionRequirement?;
  if (missionRequirement == null) {
    return const Scaffold(
      body: Center(child: Text('Missing mission configuration')),
    );
  }

  final missions = (extra['missions'] as List?)?.cast<MissionRequirement>();
  final missionIndex = extra['missionIndex'] as int?;
  final totalMissions = extra['totalMissions'] as int?;
  final alarmId =
      (extra['alarmId'] as String?) ?? (previewMode ? 'preview' : null);
  final isEarlyWake = extra['isEarlyWake'] as bool? ?? false;

  if (alarmId == null) {
    return const Scaffold(
      body: Center(child: Text('Missing alarm identifier')),
    );
  }

  if (missionRequirement is SelfieMission) {
    return SelfieExecutionScreen(
      alarmId: alarmId,
      requireMirror: missionRequirement.requireMirror,
      missions: missions,
      missionIndex: missionIndex,
      totalMissions: totalMissions,
      previewMode: previewMode,
      skipAfterAttempts: missionRequirement.skipAfterAttempts,
      disableSkip: missionRequirement.disableSkip,
      isEarlyWake: isEarlyWake,
    );
  } else if (missionRequirement is ShakeMission) {
    return ShakeExecutionScreen(
      alarmId: alarmId,
      targetCount: missionRequirement.targetCount,
      sensitivity: missionRequirement.sensitivity,
      missions: missions,
      missionIndex: missionIndex,
      totalMissions: totalMissions,
      previewMode: previewMode,
      isEarlyWake: isEarlyWake,
    );
  } else if (missionRequirement is ShapeMission) {
    return ShapeExecutionScreen(
      alarmId: alarmId,
      eligibleShapes: missionRequirement.eligibleShapes,
      passingScore: missionRequirement.passingScore,
      missions: missions,
      missionIndex: missionIndex,
      totalMissions: totalMissions,
      previewMode: previewMode,
      skipAfterAttempts: missionRequirement.skipAfterAttempts,
      disableSkip: missionRequirement.disableSkip,
      isEarlyWake: isEarlyWake,
    );
  }

  return const Scaffold(body: Center(child: Text('Unknown mission type')));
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
