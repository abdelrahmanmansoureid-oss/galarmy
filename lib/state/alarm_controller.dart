import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/app_settings.dart';
import '../models/location_alarm.dart';
import '../services/alarm_audio_service.dart';
import '../services/alarm_storage_service.dart';
import '../services/geofence_evaluator.dart';
import '../services/geofence_service.dart';
import '../services/google_backup_service.dart';
import '../services/notification_service.dart';
import '../services/time_alarm_evaluator.dart';

class AlarmController extends ChangeNotifier {
  final AlarmStorageService _storage;
  final AlarmAudioService _audio;
  final GeofenceService _geofence;
  final NotificationService _notifications;
  final GoogleBackupService _googleBackup;

  List<LocationAlarm> _alarms = [];
  AppSettings _settings = const AppSettings();
  LocationAlarm? _activeRingingAlarm;
  Position? _currentPosition;
  LocationPermission _permission = LocationPermission.denied;
  bool _locationServiceEnabled = true;
  bool _notificationGranted = false;
  bool _batteryOptimizationIgnored = false;
  bool _exactAlarmGranted = true;
  bool _isMonitoring = false;
  bool _isLoading = true;
  bool _isSyncingGoogle = false;
  bool _disposed = false;
  Future<void>? _refreshPermissionsFuture;

  StreamSubscription<Position>? _foregroundPosSub;
  Timer? _timeCheckTimer;
  StreamSubscription<Map<String, dynamic>?>? _bgTriggerSub;
  StreamSubscription<Map<String, dynamic>?>? _bgPosSub;
  StreamSubscription<String>? _notifTapSub;

  AlarmController({
    AlarmStorageService? storage,
    AlarmAudioService? audio,
    GeofenceService? geofence,
    NotificationService? notifications,
    GoogleBackupService? googleBackup,
  })  : _storage = storage ?? AlarmStorageService(),
        _audio = audio ?? AlarmAudioService(),
        _geofence = geofence ?? GeofenceService(),
        _notifications = notifications ?? NotificationService(),
        _googleBackup = googleBackup ?? GoogleBackupService();

  List<LocationAlarm> get alarms => List.unmodifiable(_alarms);
  AppSettings get settings => _settings;
  ThemeMode get themeMode => _settings.themeMode;
  Locale? get locale => _settings.locale;
  String get languageSetting => _settings.languageCode;
  LocationAlarm? get activeRingingAlarm => _activeRingingAlarm;
  Position? get currentPosition => _currentPosition;
  LocationPermission get permission => _permission;
  bool get locationServiceEnabled => _locationServiceEnabled;
  bool get notificationGranted => _notificationGranted;
  bool get batteryOptimizationIgnored => _batteryOptimizationIgnored;
  bool get exactAlarmGranted => _exactAlarmGranted;
  bool get isMonitoring => _isMonitoring;
  bool get isLoading => _isLoading;
  bool get isSyncingGoogle => _isSyncingGoogle;

  GoogleSignInAccount? get googleUser => _googleBackup.currentUser;
  bool get isGoogleSignedIn => _googleBackup.isSignedIn;

  bool get hasAnyEnabledAlarm => _alarms.any((a) => a.isEnabled);
  bool get hasAnyEnabledLocationAlarm =>
      _alarms.any((a) => a.isEnabled && a.isLocationAlarm);
  bool get hasAnyEnabledTimeAlarm =>
      _alarms.any((a) => a.isEnabled && a.isTimeAlarm);

  bool get hasBackgroundPermission =>
      _permission == LocationPermission.always;

  bool get hasAnyLocationPermission =>
      _permission == LocationPermission.always ||
      _permission == LocationPermission.whileInUse;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    await _notifications.initialize();
    _settings = await _storage.loadSettings();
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

    if (hasAnyEnabledTimeAlarm ||
        (hasAnyEnabledLocationAlarm && hasAnyLocationPermission)) {
      await startMonitoring();
    }

    _isLoading = false;
    notifyListeners();

    if (_settings.autoSyncGoogle || _settings.lastSyncedAt != null) {
      unawaited(
        Future<void>.delayed(const Duration(seconds: 2), () async {
          if (_disposed) return;
          final account = await _googleBackup.trySilentSignIn();
          if (!_disposed && account != null) {
            notifyListeners();
          }
        }),
      );
    }
  }

  Future<void> refreshPermissionStatus() {
    return _refreshPermissionsFuture ??=
        _doRefreshPermissionStatus().whenComplete(() {
      _refreshPermissionsFuture = null;
    });
  }

  Future<void> _doRefreshPermissionStatus() async {
    try {
      _locationServiceEnabled = await Geolocator.isLocationServiceEnabled();
      _permission = await Geolocator.checkPermission();
      if (!kIsWeb) {
        _notificationGranted = await Permission.notification.isGranted;
        if (defaultTargetPlatform == TargetPlatform.android) {
          _batteryOptimizationIgnored =
              await Permission.ignoreBatteryOptimizations.isGranted;
          _exactAlarmGranted = await Permission.scheduleExactAlarm.isGranted;
        }
      }
      if (hasAnyLocationPermission && _locationServiceEnabled) {
        _currentPosition ??= await Geolocator.getLastKnownPosition();
        if (hasAnyEnabledLocationAlarm) {
          await startMonitoring();
        }
      }
    } catch (_) {
      // Safe fallback on unsupported desktop test runners.
    }
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<bool> requestLocationAndNotificationPermissions() async {
    try {
      await _notifications.requestPermissions();
      if (!kIsWeb) {
        await Permission.notification.request();
      }
    } catch (_) {}

    _locationServiceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!_locationServiceEnabled) {
      await refreshPermissionStatus();
      return false;
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }

    // Request Always/Background location if foreground location was just allowed.
    if (perm == LocationPermission.whileInUse) {
      try {
        await Permission.locationAlways.request();
        perm = await Geolocator.checkPermission();
      } catch (_) {}
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        if (!await Permission.scheduleExactAlarm.isGranted) {
          await Permission.scheduleExactAlarm.request();
        }
        if (!await Permission.ignoreBatteryOptimizations.isGranted) {
          await Permission.ignoreBatteryOptimizations.request();
        }
      } catch (_) {}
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
      await _syncMonitoringState();
    }
    await refreshPermissionStatus();
    return hasAnyLocationPermission;
  }

  Future<void> requestBackgroundLocationPermission() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.whileInUse) {
        await Permission.locationAlways.request();
      } else if (perm == LocationPermission.deniedForever) {
        await openAppSettings();
      }
    } catch (_) {}
    await refreshPermissionStatus();
  }

  Future<void> requestNotificationPermission() async {
    try {
      await _notifications.requestPermissions();
      final status = await Permission.notification.request();
      if (status.isPermanentlyDenied) {
        await openAppSettings();
      }
    } catch (_) {}
    await refreshPermissionStatus();
  }

  Future<void> requestBatteryOptimizationPermission() async {
    try {
      await Permission.ignoreBatteryOptimizations.request();
    } catch (_) {}
    await refreshPermissionStatus();
  }

  Future<void> requestExactAlarmPermission() async {
    try {
      await Permission.scheduleExactAlarm.request();
    } catch (_) {}
    await refreshPermissionStatus();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    await _storage.saveSettings(_settings);
    notifyListeners();
    _autoSyncInBackground();
  }

  Future<void> setLanguageCode(String code) async {
    _settings = _settings.copyWith(languageCode: code);
    await _storage.saveSettings(_settings);
    notifyListeners();
    _autoSyncInBackground();
  }

  Future<void> setAutoSyncGoogle(bool enabled) async {
    _settings = _settings.copyWith(autoSyncGoogle: enabled);
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<GoogleSignInOutcome> signInWithGoogle() async {
    final outcome = await _googleBackup.signIn();
    notifyListeners();
    return outcome;
  }

  String exportBackupJson() {
    return GoogleBackupService.encodeBackupJson(
      alarms: _alarms,
      settings: _settings,
    );
  }

  Future<void> importBackupJson(String rawJson) async {
    final payload = GoogleBackupService.decodeBackupJson(rawJson);
    _alarms = payload.alarms;
    _settings = payload.settings.copyWith(lastSyncedAt: DateTime.now());
    await _storage.saveAlarms(_alarms);
    await _storage.saveSettings(_settings);
    await _syncMonitoringState();
    notifyListeners();
  }

  Future<void> signOutGoogle() async {
    await _googleBackup.signOut();
    notifyListeners();
  }

  Future<bool> backupToGoogle() async {
    if (!isGoogleSignedIn) return false;
    _isSyncingGoogle = true;
    notifyListeners();
    try {
      final now = DateTime.now();
      final nextSettings = _settings.copyWith(lastSyncedAt: now);
      await _googleBackup.uploadBackup(alarms: _alarms, settings: nextSettings);
      _settings = nextSettings;
      await _storage.saveSettings(_settings);
      return true;
    } catch (_) {
      return false;
    } finally {
      _isSyncingGoogle = false;
      notifyListeners();
    }
  }

  /// Returns `true` if a backup was restored, `false` if none existed, or
  /// throws on network/auth error.
  Future<bool> restoreFromGoogle() async {
    if (!isGoogleSignedIn) return false;
    _isSyncingGoogle = true;
    notifyListeners();
    try {
      final payload = await _googleBackup.restoreBackup();
      if (payload == null) return false;

      _alarms = payload.alarms;
      _settings = payload.settings.copyWith(lastSyncedAt: DateTime.now());
      await _storage.saveAlarms(_alarms);
      await _storage.saveSettings(_settings);
      if (hasAnyEnabledAlarm && hasAnyLocationPermission) {
        await startMonitoring();
      }
      return true;
    } finally {
      _isSyncingGoogle = false;
      notifyListeners();
    }
  }

  void _autoSyncInBackground() {
    if (_settings.autoSyncGoogle && isGoogleSignedIn) {
      unawaited(backupToGoogle());
    }
  }

  Future<void> startMonitoring() async {
    final canTrackLocation = hasAnyLocationPermission && hasAnyEnabledLocationAlarm;
    if (!hasAnyEnabledTimeAlarm && !canTrackLocation) return;

    try {
      await _geofence.startMonitoring();
    } catch (_) {}

    _timeCheckTimer?.cancel();
    if (hasAnyEnabledTimeAlarm) {
      _timeCheckTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        _evaluateForegroundTime();
      });
    }

    await _foregroundPosSub?.cancel();
    _foregroundPosSub = null;
    if (canTrackLocation) {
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
    }

    _isMonitoring = true;
    notifyListeners();
  }

  Future<void> stopMonitoring() async {
    _timeCheckTimer?.cancel();
    _timeCheckTimer = null;
    await _foregroundPosSub?.cancel();
    _foregroundPosSub = null;
    try {
      await _geofence.stopMonitoring();
    } catch (_) {}
    _isMonitoring = false;
    notifyListeners();
  }

  Future<void> _evaluateForegroundTime() async {
    if (_activeRingingAlarm != null) return;
    final result = TimeAlarmEvaluator.evaluate(
      alarms: _alarms,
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
    } else {
      await _audio.lockDeviceVolume();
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

  Future<void> _syncMonitoringState() async {
    final shouldMonitor = hasAnyEnabledTimeAlarm ||
        (hasAnyEnabledLocationAlarm && hasAnyLocationPermission);
    if (shouldMonitor) {
      await startMonitoring();
    } else if (_isMonitoring) {
      await stopMonitoring();
    }
  }

  Future<void> addAlarm(LocationAlarm alarm) async {
    _alarms = [alarm, ..._alarms];
    await _storage.saveAlarms(_alarms);
    await _syncMonitoringState();
    notifyListeners();
    _autoSyncInBackground();
  }

  Future<void> updateAlarm(LocationAlarm updated) async {
    final cleaned = updated.copyWith(clearLastTriggeredMinuteKey: true);
    _alarms = _alarms.map((a) => a.id == cleaned.id ? cleaned : a).toList();
    await _storage.saveAlarms(_alarms);
    await _syncMonitoringState();
    notifyListeners();
    _autoSyncInBackground();
  }

  Future<void> toggleAlarm(String alarmId, bool enabled) async {
    _alarms = _alarms.map((a) {
      if (a.id == alarmId) {
        return a.copyWith(
          isEnabled: enabled,
          wasInsideZone: false,
          clearSnooze: true,
          clearLastTriggeredMinuteKey: true,
        );
      }
      return a;
    }).toList();
    await _storage.saveAlarms(_alarms);
    await _syncMonitoringState();
    notifyListeners();
    _autoSyncInBackground();
  }

  Future<void> deleteAlarm(String alarmId) async {
    _alarms = _alarms.where((a) => a.id != alarmId).toList();
    await _storage.saveAlarms(_alarms);
    await _syncMonitoringState();
    notifyListeners();
    _autoSyncInBackground();
  }

  double? distanceTo(LocationAlarm alarm) {
    if (alarm.isTimeAlarm) return null;
    final pos = _currentPosition;
    if (pos == null) return null;
    return alarm.distanceFrom(pos.latitude, pos.longitude);
  }

  @override
  void dispose() {
    _disposed = true;
    _timeCheckTimer?.cancel();
    _foregroundPosSub?.cancel();
    _bgTriggerSub?.cancel();
    _bgPosSub?.cancel();
    _notifTapSub?.cancel();
    _audio.dispose();
    _notifications.dispose();
    super.dispose();
  }
}
