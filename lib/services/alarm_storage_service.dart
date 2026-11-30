import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/location_alarm.dart';

class AlarmStorageService {
  static const String _alarmsKey = 'galarmy_location_alarms_v1';
  static const String _ringingAlarmIdKey = 'galarmy_ringing_alarm_id_v1';
  static const String _settingsKey = 'galarmy_app_settings_v1';

  Future<List<LocationAlarm>> loadAlarms({bool reload = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (reload) {
      await prefs.reload();
    }
    final raw = prefs.getString(_alarmsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => LocationAlarm.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAlarms(List<LocationAlarm> alarms) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(alarms.map((a) => a.toJson()).toList());
    await prefs.setString(_alarmsKey, encoded);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<String?> getRingingAlarmId({bool reload = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (reload) {
      await prefs.reload();
    }
    return prefs.getString(_ringingAlarmIdKey);
  }

  Future<void> setRingingAlarmId(String? alarmId) async {
    final prefs = await SharedPreferences.getInstance();
    if (alarmId == null) {
      await prefs.remove(_ringingAlarmIdKey);
    } else {
      await prefs.setString(_ringingAlarmIdKey, alarmId);
    }
  }
}
