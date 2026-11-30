import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/l10n/app_localizations.dart';
import 'package:galarmy/models/location_alarm.dart';
import 'package:galarmy/screens/alarm_editor_screen.dart';
import 'package:galarmy/services/time_alarm_evaluator.dart';
import 'package:galarmy/state/alarm_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TimeAlarmEvaluator & AlarmType.time', () {
    test('round-trips JSON for time alarm', () {
      const alarm = LocationAlarm(
        id: 't1',
        alarmType: AlarmType.time,
        label: 'Morning Wakeup',
        hour: 6,
        minute: 45,
        activeDays: [1, 2, 3, 4, 5],
      );
      final decoded = LocationAlarm.fromJson(alarm.toJson());
      expect(decoded.alarmType, AlarmType.time);
      expect(decoded.isTimeAlarm, isTrue);
      expect(decoded.hour, 6);
      expect(decoded.minute, 45);
      expect(decoded.formattedTime, '6:45 AM');
    });

    test('triggers once per matching minute and respects triggerOnce', () {
      final monday7am = DateTime(2026, 11, 30, 7, 0);
      const recurring = LocationAlarm(
        id: 't2',
        alarmType: AlarmType.time,
        label: 'Wake',
        hour: 7,
        minute: 0,
      );

      final first = TimeAlarmEvaluator.evaluate(
        alarms: [recurring],
        now: monday7am,
      );
      expect(first.triggeredAlarm, isNotNull);
      expect(first.updatedAlarms.first.isEnabled, isTrue);

      // Same minute should not re-trigger
      final sameMin = TimeAlarmEvaluator.evaluate(
        alarms: first.updatedAlarms,
        now: monday7am.add(const Duration(seconds: 20)),
      );
      expect(sameMin.triggeredAlarm, isNull);

      // One-shot disables after trigger
      final once = recurring.copyWith(triggerMode: TriggerMode.triggerOnce);
      final onceRes = TimeAlarmEvaluator.evaluate(
        alarms: [once],
        now: monday7am,
      );
      expect(onceRes.triggeredAlarm, isNotNull);
      expect(onceRes.updatedAlarms.first.isEnabled, isFalse);
    });

    test('triggers when snooze expires', () {
      final base = DateTime(2026, 11, 30, 7, 0);
      final snoozed = LocationAlarm(
        id: 't3',
        alarmType: AlarmType.time,
        label: 'Snoozed',
        hour: 7,
        minute: 0,
        lastTriggeredMinuteKey: TimeAlarmEvaluator.minuteKey(base),
        snoozedUntil: base.add(const Duration(minutes: 5)),
      );

      final before = TimeAlarmEvaluator.evaluate(
        alarms: [snoozed],
        now: base.add(const Duration(minutes: 3)),
      );
      expect(before.triggeredAlarm, isNull);

      final after = TimeAlarmEvaluator.evaluate(
        alarms: [snoozed],
        now: base.add(const Duration(minutes: 5)),
      );
      expect(after.triggeredAlarm, isNotNull);
      expect(after.updatedAlarms.first.snoozedUntil, isNull);
    });

    testWidgets('AlarmEditorScreen switches between By Location and By Time',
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

      expect(find.text('Target Location & Radius'), findsOneWidget);
      await tester.tap(find.text('By Time'));
      await tester.pumpAndSettle();

      expect(find.text('Alarm Time'), findsOneWidget);
      expect(find.textContaining('Rings in'), findsOneWidget);
      expect(find.text('Target Location & Radius'), findsNothing);
    });
  });
}
