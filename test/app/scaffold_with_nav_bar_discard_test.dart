import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/router.dart';
import 'package:willup/app/theme/accent_color_provider.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/presentation/create_edit_alarm_screen.dart';
import 'package:willup/features/alarm/presentation/alarms_page.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAlarmsNotifier extends AlarmsNotifier {
  @override
  AsyncValue<List<Alarm>> build() => const AsyncValue.data([]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const alarmTonesChannel = MethodChannel('com.willup/alarm_tones');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(alarmTonesChannel, (call) async {
          if (call.method == 'getAlarmTones') {
            return <dynamic>[];
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(alarmTonesChannel, null);
  });

  testWidgets('alarm editor is full-screen and discard returns to alarms', (
    tester,
  ) async {
    late GoRouter router;

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accentStorage = AccentColorStorage(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmsProvider.overrideWith(FakeAlarmsNotifier.new),
          accentColorStorageProvider.overrideWithValue(accentStorage),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            router = createRouter(ref);
            return MaterialApp.router(routerConfig: router);
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    router.go('/alarms/create');
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Test alarm');
    await tester.pump();

    expect(find.byType(BottomNavigationBar), findsNothing);
    expect(find.byType(CreateEditAlarmScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Discard Changes'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.byType(CreateEditAlarmScreen), findsNothing);
    expect(find.byType(AlarmsPage), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });
}
