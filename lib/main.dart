import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:willup/app/router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/notification_service.dart';
import 'package:willup/core/services/alarm_scheduler_service.dart';
import 'package:willup/features/modes/data/modes_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  await AlarmSchedulerService.init();
  await ModesRepository.instance.init();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  static const platform = MethodChannel('com.example.willup/alarm');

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
      if (route != null && route == '/alarm-ringing') {
        developer.log('Navigating to alarm ringing screen', name: 'AlarmFlow');
        // Navigate to alarm ringing screen
        appRouter.go('/alarm-ringing');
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
        final route = call.arguments as String?;
        developer.log('Navigating to route: $route', name: 'AlarmFlow');
        if (route != null) {
          appRouter.go(route);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'WillUp',
      theme: darkTheme,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}

