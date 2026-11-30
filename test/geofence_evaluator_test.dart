import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/models/location_alarm.dart';
import 'package:galarmy/services/geofence_evaluator.dart';

void main() {
  LocationAlarm makeAlarm({
    bool enabled = true,
    TriggerMode mode = TriggerMode.onEnterRecurring,
    List<int> days = const [],
    bool wasInside = false,
    DateTime? snoozedUntil,
  }) {
    return LocationAlarm(
      id: 'alarm-1',
      label: 'Office',
      locationName: 'HQ',
      latitude: 37.7749,
      longitude: -122.4194,
      radiusMeters: 300,
      isEnabled: enabled,
      triggerMode: mode,
      activeDays: days,
      wasInsideZone: wasInside,
      snoozedUntil: snoozedUntil,
    );
  }

  group('GeofenceEvaluator', () {
    final monday = DateTime(2026, 11, 30, 9, 0); // Monday

    test('triggers when entering zone from outside', () {
      final res = GeofenceEvaluator.evaluate(
        alarms: [makeAlarm()],
        latitude: 37.7750,
        longitude: -122.4194,
        now: monday,
      );

      expect(res.triggeredAlarm, isNotNull);
      expect(res.updatedAlarms.first.wasInsideZone, isTrue);
    });

    test('does not re-trigger while remaining inside zone', () {
      final res = GeofenceEvaluator.evaluate(
        alarms: [makeAlarm(wasInside: true)],
        latitude: 37.7750,
        longitude: -122.4194,
        now: monday,
      );

      expect(res.triggeredAlarm, isNull);
    });

    test('resets wasInsideZone after exiting zone', () {
      final res = GeofenceEvaluator.evaluate(
        alarms: [makeAlarm(wasInside: true)],
        latitude: 37.8000,
        longitude: -122.4194,
        now: monday,
      );

      expect(res.triggeredAlarm, isNull);
      expect(res.updatedAlarms.first.wasInsideZone, isFalse);
      expect(res.hasChanges, isTrue);
    });

    test('disables triggerOnce alarm after firing', () {
      final res = GeofenceEvaluator.evaluate(
        alarms: [makeAlarm(mode: TriggerMode.triggerOnce)],
        latitude: 37.7750,
        longitude: -122.4194,
        now: monday,
      );

      expect(res.triggeredAlarm, isNotNull);
      expect(res.updatedAlarms.first.isEnabled, isFalse);
    });

    test('respects active weekday filter', () {
      final res = GeofenceEvaluator.evaluate(
        alarms: [makeAlarm(days: [DateTime.sunday])],
        latitude: 37.7750,
        longitude: -122.4194,
        now: monday,
      );

      expect(res.triggeredAlarm, isNull);
    });

    test('suppresses during snooze and re-triggers when snooze expires', () {
      final snoozed = makeAlarm(
        wasInside: true,
        snoozedUntil: monday.add(const Duration(minutes: 5)),
      );

      final duringSnooze = GeofenceEvaluator.evaluate(
        alarms: [snoozed],
        latitude: 37.7750,
        longitude: -122.4194,
        now: monday.add(const Duration(minutes: 2)),
      );
      expect(duringSnooze.triggeredAlarm, isNull);

      final afterSnooze = GeofenceEvaluator.evaluate(
        alarms: [snoozed],
        latitude: 37.7750,
        longitude: -122.4194,
        now: monday.add(const Duration(minutes: 5)),
      );
      expect(afterSnooze.triggeredAlarm, isNotNull);
      expect(afterSnooze.updatedAlarms.first.snoozedUntil, isNull);
    });
  });
}
