import '../models/location_alarm.dart';

class TimeEvalResult {
  final List<LocationAlarm> updatedAlarms;
  final LocationAlarm? triggeredAlarm;
  final bool hasChanges;

  const TimeEvalResult({
    required this.updatedAlarms,
    required this.triggeredAlarm,
    required this.hasChanges,
  });
}

class TimeAlarmEvaluator {
  static String minuteKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-$m-${d}T$hh:$mm';
  }

  /// Evaluates all enabled [AlarmType.time] alarms against [now].
  static TimeEvalResult evaluate({
    required List<LocationAlarm> alarms,
    required DateTime now,
  }) {
    LocationAlarm? triggeredAlarm;
    var hasChanges = false;
    final updated = <LocationAlarm>[];
    final currentKey = minuteKey(now);

    for (final alarm in alarms) {
      if (!alarm.isTimeAlarm || !alarm.isEnabled) {
        updated.add(alarm);
        continue;
      }

      final snoozeExpired =
          alarm.snoozedUntil != null && !now.isBefore(alarm.snoozedUntil!);
      final isCurrentlySnoozed = alarm.isSnoozedAt(now);
      final matchesClock = now.hour == alarm.hour &&
          now.minute == alarm.minute &&
          alarm.isActiveOnDay(now) &&
          alarm.lastTriggeredMinuteKey != currentKey;

      final shouldTrigger =
          triggeredAlarm == null && !isCurrentlySnoozed && (snoozeExpired || matchesClock);

      if (shouldTrigger) {
        hasChanges = true;
        final nextAlarm = alarm.copyWith(
          lastTriggeredMinuteKey: currentKey,
          lastTriggeredAt: now,
          clearSnooze: true,
          isEnabled: alarm.triggerMode == TriggerMode.triggerOnce
              ? false
              : alarm.isEnabled,
        );
        triggeredAlarm = nextAlarm;
        updated.add(nextAlarm);
      } else {
        updated.add(alarm);
      }
    }

    return TimeEvalResult(
      updatedAlarms: updated,
      triggeredAlarm: triggeredAlarm,
      hasChanges: hasChanges,
    );
  }
}
