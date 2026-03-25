import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:willup/app/router.dart';
import 'package:willup/app/theme/accent_color_provider.dart';
import 'package:willup/app/theme/accent_palette.dart';
import 'package:willup/app/theme/app_theme.dart';
import 'package:willup/core/security/encryption_service.dart';
import 'package:willup/core/services/alarm_scheduler_service.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/core/services/notification_service.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/alarm/services/alarm_repository.dart';
import 'package:willup/features/onboarding/providers/onboarding_provider.dart';
import 'package:willup/features/missions/services/stale_config_cleaner.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait for the entire app
  // Individual screens can override this if needed (e.g., mode session screen)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Hive for local storage
  await Hive.initFlutter();

  // Initialize timezone data
  tz.initializeTimeZones();

  // Detect device timezone from native side and configure Timezone package
  try {
    const MethodChannel timezoneChannel = MethodChannel(
      'com.willup.app/device',
    );
    final String? timeZoneName = await timezoneChannel.invokeMethod<String>(
      'getLocalTimezone',
    );
    if (timeZoneName != null && timeZoneName.isNotEmpty) {
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      developer.log(
        'Timezone initialized to $timeZoneName',
        name: 'TimezoneInit',
      );
    } else {
      developer.log(
        'Device timezone unavailable, using default.',
        name: 'TimezoneInit',
      );
    }
  } catch (error, stackTrace) {
    developer.log(
      'Failed to determine device timezone, falling back to default.',
      name: 'TimezoneInit',
      error: error,
      stackTrace: stackTrace,
    );
  }

  // Initialize encryption service before any encrypted storage
  await EncryptionService.instance.init();

  await NotificationService.init();
  await AlarmSchedulerService.init();
  await ModesRepository.instance.init();
  await AlarmRepository.instance.init();
  // Re-schedule all enabled alarms to recover from device reboots
  await AlarmRepository.instance.resyncAllAlarms();
  // Clean up stale alarm configs from force-closed missions
  await StaleConfigCleaner.cleanupOnLaunch();

  final preference = await SharedPreferences.getInstance();
  final accentStorage = AccentColorStorage(preference);
  final initialAccent =
      accentStorage.loadAccentColor() ?? defaultAccentColorOption;

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preference),
        accentColorStorageProvider.overrideWithValue(accentStorage),
        accentColorInitialProvider.overrideWithValue(initialAccent),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  static const platform = MethodChannel('com.willup.app/alarm');
  late final GoRouter _router;
  bool _routerReady = false;
  final List<_PendingNavigation> _pendingNavigations = <_PendingNavigation>[];
  bool _navigationScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupMethodCallHandler();
    ref.read(modeSessionControllerProvider.notifier).initialize();
    _router = createRouter(ref);
    _routerReady = true;
    _scheduleNavigationFlush();

    // Check initial route after first frame is rendered
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkInitialRoute();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When app comes to foreground, check if we should navigate to alarm screen
    if (state == AppLifecycleState.resumed) {
      developer.log('App resumed, checking for alarm route', name: 'AlarmFlow');
      _checkInitialRoute();
      _showSessionIfActive();
    }
  }

  Future<void> _checkInitialRoute() async {
    try {
      final route = await platform.invokeMethod('getInitialRoute');
      developer.log('Initial route from native: $route', name: 'AlarmFlow');
      if (route != null) {
        _navigateToRoute(route);
        return;
      }

      // Check for active mission (user was in mission, closed app, reopened)
      final activeMissionUuid = await NativeAlarmService.getActiveMissionUuid();
      if (activeMissionUuid != null) {
        developer.log(
          'Active mission detected: $activeMissionUuid, redirecting to alarm ringing',
          name: 'AlarmFlow',
        );
        // Navigate to alarm ringing with alarmId query param (early wake mode)
        _navigateToRoute('/alarm-ringing?alarmId=$activeMissionUuid');
        return;
      }

      await _showSessionIfActive();
    } catch (e) {
      developer.log('Error checking initial route: $e', name: 'AlarmFlow');
    }
  }

  void _setupMethodCallHandler() {
    // Listen for navigation callbacks from native
    platform.setMethodCallHandler((call) async {
      developer.log(
        'Received method call from native: ${call.method}',
        name: 'AlarmFlow',
      );
      if (call.method == 'navigateToRoute') {
        final dynamic payload = call.arguments;
        if (payload is String) {
          developer.log('Navigating to route: $payload', name: 'AlarmFlow');
          _navigateToRoute(payload);
        } else if (payload is Map) {
          final route = payload['route'] as String?;
          final extra = payload['extra'];
          developer.log(
            'Navigating to route: $route with extra: $extra',
            name: 'AlarmFlow',
          );
          if (route != null) {
            _navigateToRoute(route, extra: extra);
          }
        }
      }
    });
  }

  void _navigateToRoute(String route, {Object? extra}) {
    _pendingNavigations.add(_PendingNavigation(route, extra));
    if (_routerReady) {
      _scheduleNavigationFlush();
    }
  }

  Future<void> _showSessionIfActive() async {
    final controller = ref.read(modeSessionControllerProvider.notifier);
    await controller.initialize();
    await controller.ensureSessionActive();
    final sessionState = ref.read(modeSessionControllerProvider);
    if (!sessionState.isActive) {
      return;
    }
    if (!_routerReady) {
      return;
    }
    final String? currentLocation = _currentLocation();
    final bool hasPendingConfirmation = _pendingNavigations.any(
      (nav) => nav.route.startsWith('/modes/confirm-start'),
    );
    if (currentLocation != null &&
        currentLocation.startsWith('/modes/confirm-start')) {
      return;
    }
    if (hasPendingConfirmation) {
      return;
    }
    if (currentLocation == '/alarm-ringing') {
      return;
    }
    final modeId = sessionState.active?.modeId;
    if (modeId == null) return;

    if (currentLocation == null ||
        !currentLocation.startsWith('/modes/session')) {
      final uri = Uri(
        path: '/modes/session',
        queryParameters: <String, String>{'modeId': modeId, 'source': 'resume'},
      );
      _navigateToRoute(uri.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final accentOption = ref.watch(accentColorProvider);
    final accentPalette = AccentPalette.fromBase(accentOption.color);
    ref.listen<ModeSessionState>(modeSessionControllerProvider, (
      previous,
      next,
    ) {
      final bool wasActive = previous?.isActive ?? false;
      final bool isActive = next.isActive;
      if (isActive && !wasActive) {
        if (_pendingNavigations.any(
          (nav) => nav.route.startsWith('/modes/confirm-start'),
        )) {
          return;
        }
        final String? current = _currentLocation();
        if (current != null && current.startsWith('/modes/confirm-start')) {
          return;
        }
        final String? modeId = next.active?.modeId;
        if (modeId == null) return;

        final uri = Uri(
          path: '/modes/session',
          queryParameters: <String, String>{
            'modeId': modeId,
            'source': 'resume',
          },
        );
        _navigateToRoute(uri.toString());
      }
    });

    return MaterialApp.router(
      title: 'WillUp',
      theme: AppTheme.dark(accentPalette),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }

  String? _currentLocation() {
    if (!_routerReady) {
      return null;
    }
    final matches = _router.routerDelegate.currentConfiguration;
    if (matches.isEmpty) {
      return null;
    }
    return matches.last.matchedLocation;
  }

  void _scheduleNavigationFlush() {
    if (_navigationScheduled || _pendingNavigations.isEmpty) {
      return;
    }
    _navigationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigationScheduled = false;
      if (!_routerReady || _pendingNavigations.isEmpty) {
        return;
      }
      final List<_PendingNavigation> pending = List<_PendingNavigation>.from(
        _pendingNavigations,
      );
      _pendingNavigations.clear();
      for (final _PendingNavigation nav in pending) {
        _performNavigation(nav.route, nav.extra);
      }
      if (_pendingNavigations.isNotEmpty) {
        _scheduleNavigationFlush();
      }
    });
  }

  void _performNavigation(String route, Object? extra) {
    if (!_routerReady) {
      _pendingNavigations.add(_PendingNavigation(route, extra));
      return;
    }
    if (route == '/alarm-ringing') {
      developer.log('Routing to alarm ringing screen', name: 'AlarmFlow');
      if (_currentLocation() != '/alarm-ringing') {
        _router.go('/alarm-ringing');
      }
      return;
    }
    developer.log('Routing to $route', name: 'Navigation');
    if (route.startsWith('/modes/session')) {
      final String? currentLocation = _currentLocation();
      if (currentLocation != null &&
          currentLocation.startsWith('/modes/session')) {
        developer.log(
          'Already showing mode session; ignoring duplicate navigation',
          name: 'Navigation',
        );
        return;
      }
      _router.push(route, extra: extra);
      return;
    }
    if (_currentLocation() == route) {
      return;
    }
    _router.go(route, extra: extra);
  }
}

class _PendingNavigation {
  const _PendingNavigation(this.route, this.extra);

  final String route;
  final Object? extra;
}
