import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/models/location_alarm.dart';
import 'package:galarmy/models/mission_config.dart';

void main() {
  group('LocationAlarm serialization and helpers', () {
    test('round-trips JSON with chained missions', () {
      const alarm = LocationAlarm(
        id: 'alarm-1',
        label: 'Central Station',
        locationName: 'Central Station, Downtown',
        latitude: 30.0626,
        longitude: 31.2497,
        radiusMeters: 450,
        isEnabled: true,
        triggerMode: TriggerMode.onEnterRecurring,
        activeDays: [1, 2, 3, 4, 5],
        sound: AlarmSound.digital,
        volume: 0.9,
        gradualVolume: false,
        vibrate: true,
        allowSnooze: false,
        snoozeMinutes: 5,
        missions: [
          MissionConfig(
            id: 'm1',
            type: MissionType.math,
            mathDifficulty: MathDifficulty.hard,
            mathCount: 4,
          ),
          MissionConfig(
            id: 'm2',
            type: MissionType.shake,
            shakeTarget: 35,
            shakeSensitivity: ShakeSensitivity.hard,
          ),
        ],
      );

      final decoded = LocationAlarm.fromJson(alarm.toJson());
      expect(decoded.id, alarm.id);
      expect(decoded.label, alarm.label);
      expect(decoded.radiusMeters, 450);
      expect(decoded.daysSummary, 'Weekdays');
      expect(decoded.sound, AlarmSound.digital);
      expect(decoded.allowSnooze, isFalse);
      expect(decoded.missions.length, 2);
      expect(decoded.missions[0].mathDifficulty, MathDifficulty.hard);
      expect(decoded.missions[1].shakeTarget, 35);
    });

    test('calculates Haversine distance accurately', () {
      const alarm = LocationAlarm(
        id: 'a1',
        label: 'Target',
        locationName: 'Test',
        latitude: 37.7749,
        longitude: -122.4194,
      );

      expect(alarm.distanceFrom(37.7749, -122.4194), lessThan(0.1));
      final approx111mNorth = alarm.distanceFrom(37.7759, -122.4194);
      expect(approx111mNorth, inInclusiveRange(105, 118));
    });
  });
}
