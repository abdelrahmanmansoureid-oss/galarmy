import 'dart:math' as math;

import '../l10n/app_localizations.dart';
import 'mission_config.dart';

enum AlarmSound {
  classic,
  digital,
  gentle,
  custom,
}

extension AlarmSoundExt on AlarmSound {
  String get displayName {
    switch (this) {
      case AlarmSound.classic:
        return 'Classic Siren';
      case AlarmSound.digital:
        return 'Digital Pulse';
      case AlarmSound.gentle:
        return 'Gentle Chime';
      case AlarmSound.custom:
        return 'Custom Ringtone';
    }
  }

  String localizedName(AppLocalizations l10n) {
    switch (this) {
      case AlarmSound.classic:
        return l10n.t('sound_classic');
      case AlarmSound.digital:
        return l10n.t('sound_digital');
      case AlarmSound.gentle:
        return l10n.t('sound_gentle');
      case AlarmSound.custom:
        return l10n.t('custom_ringtone');
    }
  }

  /// Asset path relative to `assets/` for built-in sounds.
  String get assetPath {
    switch (this) {
      case AlarmSound.classic:
      case AlarmSound.custom:
        return 'sounds/classic_alarm.wav';
      case AlarmSound.digital:
        return 'sounds/digital_pulse.wav';
      case AlarmSound.gentle:
        return 'sounds/gentle_chime.wav';
    }
  }
}

enum TriggerMode {
  onEnterRecurring,
  triggerOnce,
}

class LocationAlarm {
  final String id;
  final String label;
  final String locationName;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final bool isEnabled;
  final TriggerMode triggerMode;

  /// Weekday numbers 1 (Mon) .. 7 (Sun). Empty means active every day.
  final List<int> activeDays;
  final AlarmSound sound;
  final String? customSoundPath;
  final String? customSoundName;
  final double volume;
  final bool gradualVolume;
  final bool vibrate;
  final bool allowSnooze;
  final int snoozeMinutes;
  final List<MissionConfig> missions;

  /// Runtime geofence tracking state so entering only triggers once per visit.
  final bool wasInsideZone;
  final DateTime? snoozedUntil;
  final DateTime? lastTriggeredAt;

  const LocationAlarm({
    required this.id,
    required this.label,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    this.radiusMeters = 300,
    this.isEnabled = true,
    this.triggerMode = TriggerMode.onEnterRecurring,
    this.activeDays = const [],
    this.sound = AlarmSound.classic,
    this.customSoundPath,
    this.customSoundName,
    this.volume = 1.0,
    this.gradualVolume = true,
    this.vibrate = true,
    this.allowSnooze = true,
    this.snoozeMinutes = 5,
    this.missions = const [],
    this.wasInsideZone = false,
    this.snoozedUntil,
    this.lastTriggeredAt,
  });

  bool isActiveOnDay(DateTime date) {
    if (activeDays.isEmpty) return true;
    return activeDays.contains(date.weekday);
  }

  bool isSnoozedAt(DateTime now) {
    if (snoozedUntil == null) return false;
    return now.isBefore(snoozedUntil!);
  }

  /// Computes great-circle Haversine distance in meters.
  double distanceFrom(double lat, double lng) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _toRadians(lat - latitude);
    final dLng = _toRadians(lng - longitude);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(latitude)) *
            math.cos(_toRadians(lat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _toRadians(double deg) => deg * (math.pi / 180.0);

  String get formattedRadius {
    if (radiusMeters >= 1000) {
      final km = radiusMeters / 1000;
      return '${km.toStringAsFixed(km.truncateToDouble() == km ? 0 : 1)} km';
    }
    return '${radiusMeters.round()} m';
  }

  String get daysSummary {
    if (activeDays.isEmpty || activeDays.length == 7) return 'Every day';
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    final sorted = [...activeDays]..sort();
    if (sorted.length == 5 && sorted[0] == 1 && sorted[4] == 5) {
      return 'Weekdays';
    }
    if (sorted.length == 2 && sorted[0] == 6 && sorted[1] == 7) {
      return 'Weekends';
    }
    return sorted.map((d) => names[d] ?? '').join(', ');
  }

  String localizedDaysSummary(AppLocalizations l10n) {
    if (activeDays.isEmpty || activeDays.length == 7) {
      return l10n.t('every_day');
    }
    final sorted = [...activeDays]..sort();
    if (sorted.length == 5 && sorted[0] == 1 && sorted[4] == 5) {
      return l10n.t('weekdays');
    }
    if (sorted.length == 2 && sorted[0] == 6 && sorted[1] == 7) {
      return l10n.t('weekends');
    }
    return sorted.map(l10n.weekdayName).join(', ');
  }

  LocationAlarm copyWith({
    String? id,
    String? label,
    String? locationName,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    bool? isEnabled,
    TriggerMode? triggerMode,
    List<int>? activeDays,
    AlarmSound? sound,
    String? customSoundPath,
    String? customSoundName,
    bool clearCustomSound = false,
    double? volume,
    bool? gradualVolume,
    bool? vibrate,
    bool? allowSnooze,
    int? snoozeMinutes,
    List<MissionConfig>? missions,
    bool? wasInsideZone,
    DateTime? snoozedUntil,
    bool clearSnooze = false,
    DateTime? lastTriggeredAt,
  }) {
    return LocationAlarm(
      id: id ?? this.id,
      label: label ?? this.label,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      isEnabled: isEnabled ?? this.isEnabled,
      triggerMode: triggerMode ?? this.triggerMode,
      activeDays: activeDays ?? this.activeDays,
      sound: sound ?? this.sound,
      customSoundPath:
          clearCustomSound ? null : (customSoundPath ?? this.customSoundPath),
      customSoundName:
          clearCustomSound ? null : (customSoundName ?? this.customSoundName),
      volume: volume ?? this.volume,
      gradualVolume: gradualVolume ?? this.gradualVolume,
      vibrate: vibrate ?? this.vibrate,
      allowSnooze: allowSnooze ?? this.allowSnooze,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      missions: missions ?? this.missions,
      wasInsideZone: wasInsideZone ?? this.wasInsideZone,
      snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
      lastTriggeredAt: lastTriggeredAt ?? this.lastTriggeredAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'locationName': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radiusMeters,
      'isEnabled': isEnabled,
      'triggerMode': triggerMode.name,
      'activeDays': activeDays,
      'sound': sound.name,
      'customSoundPath': customSoundPath,
      'customSoundName': customSoundName,
      'volume': volume,
      'gradualVolume': gradualVolume,
      'vibrate': vibrate,
      'allowSnooze': allowSnooze,
      'snoozeMinutes': snoozeMinutes,
      'missions': missions.map((m) => m.toJson()).toList(),
      'wasInsideZone': wasInsideZone,
      'snoozedUntil': snoozedUntil?.toIso8601String(),
      'lastTriggeredAt': lastTriggeredAt?.toIso8601String(),
    };
  }

  factory LocationAlarm.fromJson(Map<String, dynamic> json) {
    return LocationAlarm(
      id: json['id'] as String,
      label: json['label'] as String? ?? 'Location Alarm',
      locationName: json['locationName'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 300,
      isEnabled: json['isEnabled'] as bool? ?? true,
      triggerMode: TriggerMode.values.firstWhere(
        (e) => e.name == json['triggerMode'],
        orElse: () => TriggerMode.onEnterRecurring,
      ),
      activeDays: (json['activeDays'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      sound: AlarmSound.values.firstWhere(
        (e) => e.name == json['sound'],
        orElse: () => AlarmSound.classic,
      ),
      customSoundPath: json['customSoundPath'] as String?,
      customSoundName: json['customSoundName'] as String?,
      volume: (json['volume'] as num?)?.toDouble() ?? 1.0,
      gradualVolume: json['gradualVolume'] as bool? ?? true,
      vibrate: json['vibrate'] as bool? ?? true,
      allowSnooze: json['allowSnooze'] as bool? ?? true,
      snoozeMinutes: (json['snoozeMinutes'] as num?)?.toInt() ?? 5,
      missions: (json['missions'] as List<dynamic>?)
              ?.map((e) => MissionConfig.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      wasInsideZone: json['wasInsideZone'] as bool? ?? false,
      snoozedUntil: json['snoozedUntil'] != null
          ? DateTime.tryParse(json['snoozedUntil'] as String)
          : null,
      lastTriggeredAt: json['lastTriggeredAt'] != null
          ? DateTime.tryParse(json['lastTriggeredAt'] as String)
          : null,
    );
  }
}
