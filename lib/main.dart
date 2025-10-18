import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:willup/app/router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/notification_service.dart';
import 'package:willup/core/services/alarm_scheduler_service.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/alarm/services/alarm_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive for local storage
  await Hive.initFlutter();

  // Initialize timezone data
  tz.initializeTimeZones();

  // Set to Melbourne timezone (Australia/Melbourne - AEDT/AEST)
  // For production: detect device timezone using platform channels or system settings
  tz.setLocalLocation(tz.getLocation('Australia/Melbourne'));

  await NotificationService.init();
  await AlarmSchedulerService.init();
  await ModesRepository.instance.init();
  await AlarmRepository.instance.init();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  static const platform = MethodChannel('com.example.willup/alarm');
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupMethodCallHandler();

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
    }
  }

  Future<void> _checkInitialRoute() async {
    try {
      final route = await platform.invokeMethod('getInitialRoute');
      developer.log('Initial route from native: $route', name: 'AlarmFlow');
      if (route != null) {
        _navigateToRoute(route);
      }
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
    if (route == '/alarm-ringing') {
      developer.log('Routing to alarm ringing screen', name: 'AlarmFlow');
      _router.go('/alarm-ringing');
      return;
    }
    developer.log('Routing to $route', name: 'Navigation');
    _router.go(route, extra: extra);
  }

  @override
  Widget build(BuildContext context) {
    // Create router with ref access
    _router = createRouter(ref);

    return MaterialApp.router(
      title: 'WillUp',
      theme: darkTheme,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
