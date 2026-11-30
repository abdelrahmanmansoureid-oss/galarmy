import '../models/location_alarm.dart';

class GeofenceEvalResult {
  final List<LocationAlarm> updatedAlarms;
  final LocationAlarm? triggeredAlarm;
  final bool hasChanges;

  const GeofenceEvalResult({
    required this.updatedAlarms,
    required this.triggeredAlarm,
    required this.hasChanges,
  });
}

class GeofenceEvaluator {
  /// Evaluates all alarms against the current coordinates and timestamp.
  ///
  /// Returns updated alarm states (`wasInsideZone`, cleared snooze, or
  /// disabled after `triggerOnce`) and at most one newly triggered alarm.
  static GeofenceEvalResult evaluate({
    required List<LocationAlarm> alarms,
    required double latitude,
    required double longitude,
    required DateTime now,
  }) {
    LocationAlarm? triggeredAlarm;
    var hasChanges = false;
    final updated = <LocationAlarm>[];

    for (final alarm in alarms) {
      if (!alarm.isLocationAlarm) {
        updated.add(alarm);
        continue;
      }
      if (!alarm.isEnabled) {
        if (alarm.wasInsideZone || alarm.snoozedUntil != null) {
          hasChanges = true;
          updated.add(alarm.copyWith(wasInsideZone: false, clearSnooze: true));
        } else {
          updated.add(alarm);
        }
        continue;
      }

      final distance = alarm.distanceFrom(latitude, longitude);
      final isInside = distance <= alarm.radiusMeters;

      if (!isInside) {
        if (alarm.wasInsideZone || alarm.snoozedUntil != null) {
          hasChanges = true;
          updated.add(alarm.copyWith(wasInsideZone: false, clearSnooze: true));
        } else {
          updated.add(alarm);
        }
        continue;
      }

      // User is inside the geofence radius.
      final snoozeExpired =
          alarm.snoozedUntil != null && !now.isBefore(alarm.snoozedUntil!);
      final isCurrentlySnoozed = alarm.isSnoozedAt(now);
      final enteredNow = !alarm.wasInsideZone;

      final shouldTrigger = triggeredAlarm == null &&
          alarm.isActiveOnDay(now) &&
          !isCurrentlySnoozed &&
          (enteredNow || snoozeExpired);

      if (shouldTrigger) {
        hasChanges = true;
        final nextAlarm = alarm.copyWith(
          wasInsideZone: true,
          clearSnooze: true,
          lastTriggeredAt: now,
          isEnabled: alarm.triggerMode == TriggerMode.triggerOnce
              ? false
              : alarm.isEnabled,
        );
        triggeredAlarm = nextAlarm;
        updated.add(nextAlarm);
      } else if (!alarm.wasInsideZone || snoozeExpired) {
        hasChanges = true;
        updated.add(alarm.copyWith(
          wasInsideZone: true,
          clearSnooze: snoozeExpired,
        ));
      } else {
        updated.add(alarm);
      }
    }

    return GeofenceEvalResult(
      updatedAlarms: updated,
      triggeredAlarm: triggeredAlarm,
      hasChanges: hasChanges,
    );
  }
}
