import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/l10n/app_localizations.dart';
import 'package:galarmy/models/location_alarm.dart';
import 'package:galarmy/screens/alarm_editor_screen.dart';
import 'package:galarmy/screens/alarm_ring_screen.dart';
import 'package:galarmy/state/alarm_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('has 6 built-in tones plus custom option', () {
    final builtIn =
        AlarmSound.values.where((s) => s != AlarmSound.custom).toList();
    expect(builtIn.length, 6);
    for (final s in builtIn) {
      expect(s.assetPath, startsWith('sounds/'));
    }
  });

  testWidgets('AlarmEditorScreen shows Every day button and hides Recurring/Once',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = AlarmController();
    await tester.runAsync(() => controller.initialize());

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [AppLocalizations.delegate],
          home: AlarmEditorScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recurring'), findsNothing);
    expect(find.text('Once only'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Every day'), findsOneWidget);
  });

  testWidgets('AlarmRingScreen renders swipe-to-stop bar when no missions assigned',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = AlarmController();
    await tester.runAsync(() => controller.initialize());

    const alarm = LocationAlarm(
      id: 'ring-1',
      label: 'Test Stop',
      locationName: 'Station',
      latitude: 30.0,
      longitude: 31.0,
      missions: [],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [AppLocalizations.delegate],
          home: AlarmRingScreen(alarm: alarm),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Swipe to stop alarm'), findsOneWidget);
  });
}
