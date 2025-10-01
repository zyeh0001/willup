import 'package:flutter/material.dart';
import 'package:willup/app/router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/notification_service.dart';
import 'package:willup/core/services/alarm_scheduler_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  await AlarmSchedulerService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
