import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/location_alarm.dart';
import '../services/alarm_audio_service.dart';
import '../services/alarm_storage_service.dart';
import '../services/geofence_evaluator.dart';
import '../services/geofence_service.dart';
import '../services/notification_service.dart';

class AlarmController extends ChangeNotifier {
  final AlarmStorageService _storage;
  final AlarmAudioService _audio;
  final GeofenceService _geofence;
  final NotificationService _notifications;

  List<LocationAlarm> _alarms = [];
  LocationAlarm? _activeRingingAlarm;
  Position? _currentPosition;
  LocationPermission _permission = LocationPermission.denied;
  bool _locationServiceEnabled = true;
  bool _isMonitoring = false;
  bool _isLoading = true;

  StreamSubscription<Position>? _foregroundPosSub;
  StreamSubscription<Map<String, dynamic>?>? _bgTriggerSub;
  StreamSubscription<Map<String, dynamic>?>? _bgPosSub;
  StreamSubscription<String>? _notifTapSub;

  AlarmController({
    AlarmStorageService? storage,
    AlarmAudioService? audio,
    GeofenceService? geofence,
    NotificationService? notifications,
  })  : _storage = storage ?? AlarmStorageService(),
        _audio = audio ?? AlarmAudioService(),
        _geofence = geofence ?? GeofenceService(),
        _notifications = notifications ?? NotificationService();

  List<LocationAlarm> get alarms => List.unmodifiable(_alarms);
  LocationAlarm? get activeRingingAlarm => _activeRingingAlarm;
  Position? get currentPosition => _currentPosition;
  LocationPermission get permission => _permission;
  bool get locationServiceEnabled => _locationServiceEnabled;
  bool get isMonitoring => _isMonitoring;
  bool get isLoading => _isLoading;

  bool get hasAnyEnabledAlarm => _alarms.any((a) => a.isEnabled);

  bool get hasBackgroundPermission =>
      _permission == LocationPermission.always;

  bool get hasAnyLocationPermission =>
      _permission == LocationPermission.always ||
      _permission == LocationPermission.whileInUse;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    await _notifications.initialize();
    _alarms = await _storage.loadAlarms();
    await refreshPermissionStatus();

    try {
      _bgTriggerSub = _geofence.onAlarmTriggered.listen((event) async {
        final alarmId = event?['alarmId'] as String?;
        if (alarmId != null) {
          await _syncAndOpenRingingAlarm(alarmId, startAudioLocally: false);
        }
      });

      _bgPosSub = _geofence.onPositionUpdate.listen((event) {
        if (event == null) return;
        final lat = (event['latitude'] as num?)?.toDouble();
        final lng = (event['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          _currentPosition = Position(
            latitude: lat,
            longitude: lng,
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          );
          notifyListeners();
        }
      });
    } catch (_) {
      // Safe fallback when background service channel is unavailable.
    }

    _notifTapSub = _notifications.onAlarmNotificationTap.listen((alarmId) {
      _syncAndOpenRingingAlarm(alarmId, startAudioLocally: false);
    });

    final pendingRingingId = await _storage.getRingingAlarmId(reload: true);
    if (pendingRingingId != null) {
      await _syncAndOpenRingingAlarm(pendingRingingId, startAudioLocally: true);
    }

    if (hasAnyEnabledAlarm && hasAnyLocationPermission) {
      await startMonitoring();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshPermissionStatus() async {
    try {
      _locationServiceEnabled = await Geolocator.isLocationServiceEnabled();
      _permission = await Geolocator.checkPermission();
      if (hasAnyLocationPermission && _locationServiceEnabled) {
        _currentPosition ??= await Geolocator.getLastKnownPosition();
      }
    } catch (_) {
      // Safe fallback on unsupported desktop test runners.
    }
    notifyListeners();
  }

  Future<bool> requestLocationAndNotificationPermissions() async {
    await _notifications.requestPermissions();
    _locationServiceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!_locationServiceEnabled) {
      notifyListeners();
      return false;
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.whileInUse) {
      // Prompt once more for "Always" on Android 10+ / iOS for background radar.
      perm = await Geolocator.requestPermission();
    }

    _permission = perm;
    if (hasAnyLocationPermission) {
      try {
        _currentPosition = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {}
      if (hasAnyEnabledAlarm) {
        await startMonitoring();
      }
    }
    notifyListeners();
    return hasAnyLocationPermission;
  }

  Future<void> startMonitoring() async {
    if (!hasAnyLocationPermission) return;

    await _geofence.startMonitoring();
    await _foregroundPosSub?.cancel();

    _foregroundPosSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen((pos) async {
      _currentPosition = pos;
      await _evaluateForegroundPosition(pos.latitude, pos.longitude);
      notifyListeners();
    });

    _isMonitoring = true;
    notifyListeners();
  }

  Future<void> stopMonitoring() async {
    await _foregroundPosSub?.cancel();
    _foregroundPosSub = null;
    await _geofence.stopMonitoring();
    _isMonitoring = false;
    notifyListeners();
  }

  Future<void> _evaluateForegroundPosition(double lat, double lng) async {
    if (_activeRingingAlarm != null) return;
    final result = GeofenceEvaluator.evaluate(
      alarms: _alarms,
      latitude: lat,
      longitude: lng,
      now: DateTime.now(),
    );

    if (result.hasChanges) {
      _alarms = result.updatedAlarms;
      await _storage.saveAlarms(_alarms);
    }

    final triggered = result.triggeredAlarm;
    if (triggered != null) {
      await _triggerAlarmLocally(triggered);
    }
  }

  Future<void> _syncAndOpenRingingAlarm(
    String alarmId, {
    required bool startAudioLocally,
  }) async {
    _alarms = await _storage.loadAlarms(reload: true);
    final match = _alarms.where((a) => a.id == alarmId).firstOrNull;
    if (match == null) return;
    _activeRingingAlarm = match;
    if (startAudioLocally && !_audio.isRinging) {
      await _audio.startAlarm(match);
    }
    notifyListeners();
  }

  Future<void> _triggerAlarmLocally(LocationAlarm alarm) async {
    _activeRingingAlarm = alarm;
    await _storage.setRingingAlarmId(alarm.id);
    await _notifications.showAlarmNotification(alarm);
    await _audio.startAlarm(alarm);
    notifyListeners();
  }

  /// Allows testing an alarm's sound, vibration, and missions immediately.
  Future<void> triggerTestAlarm(LocationAlarm alarm) async {
    await _triggerAlarmLocally(alarm);
  }

  Future<void> dismissActiveAlarm() async {
    await _audio.stopAlarm();
    _geofence.stopBackgroundAudio();
    await _notifications.cancelAlarmNotification();
    await _storage.setRingingAlarmId(null);
    _activeRingingAlarm = null;
    notifyListeners();
  }

  Future<void> snoozeActiveAlarm() async {
    final active = _activeRingingAlarm;
    if (active == null) return;

    final snoozeUntil =
        DateTime.now().add(Duration(minutes: active.snoozeMinutes));
    _alarms = _alarms.map((a) {
      if (a.id == active.id) {
        return a.copyWith(
          isEnabled: true,
          snoozedUntil: snoozeUntil,
        );
      }
      return a;
    }).toList();
    await _storage.saveAlarms(_alarms);

    await dismissActiveAlarm();
  }

  Future<void> addAlarm(LocationAlarm alarm) async {
    _alarms = [alarm, ..._alarms];
    await _storage.saveAlarms(_alarms);
    if (alarm.isEnabled && hasAnyLocationPermission && !_isMonitoring) {
      await startMonitoring();
    }
    notifyListeners();
  }

  Future<void> updateAlarm(LocationAlarm updated) async {
    _alarms = _alarms.map((a) => a.id == updated.id ? updated : a).toList();
    await _storage.saveAlarms(_alarms);
    if (hasAnyEnabledAlarm && hasAnyLocationPermission && !_isMonitoring) {
      await startMonitoring();
    } else if (!hasAnyEnabledAlarm && _isMonitoring) {
      await stopMonitoring();
    }
    notifyListeners();
  }

  Future<void> toggleAlarm(String alarmId, bool enabled) async {
    _alarms = _alarms.map((a) {
      if (a.id == alarmId) {
        return a.copyWith(
          isEnabled: enabled,
          wasInsideZone: false,
          clearSnooze: true,
        );
      }
      return a;
    }).toList();
    await _storage.saveAlarms(_alarms);
    if (hasAnyEnabledAlarm && hasAnyLocationPermission && !_isMonitoring) {
      await startMonitoring();
    } else if (!hasAnyEnabledAlarm && _isMonitoring) {
      await stopMonitoring();
    }
    notifyListeners();
  }

  Future<void> deleteAlarm(String alarmId) async {
    _alarms = _alarms.where((a) => a.id != alarmId).toList();
    await _storage.saveAlarms(_alarms);
    if (!hasAnyEnabledAlarm && _isMonitoring) {
      await stopMonitoring();
    }
    notifyListeners();
  }

  double? distanceTo(LocationAlarm alarm) {
    final pos = _currentPosition;
    if (pos == null) return null;
    return alarm.distanceFrom(pos.latitude, pos.longitude);
  }

  @override
  void dispose() {
    _foregroundPosSub?.cancel();
    _bgTriggerSub?.cancel();
    _bgPosSub?.cancel();
    _notifTapSub?.cancel();
    _audio.dispose();
    _notifications.dispose();
    super.dispose();
  }
}
