import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';

import 'alarm_audio_service.dart';
import 'alarm_storage_service.dart';
import 'geofence_evaluator.dart';
import 'notification_service.dart';
import 'time_alarm_evaluator.dart';

@pragma('vm:entry-point')
void onBackgroundServiceStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  final storage = AlarmStorageService();
  final notifications = NotificationService();
  final audio = AlarmAudioService();
  await notifications.initialize();

  StreamSubscription<Position>? positionSub;
  Timer? timeCheckTimer;

  Future<void> triggerInBg(triggered) async {
    await storage.setRingingAlarmId(triggered.id);
    await notifications.showAlarmNotification(triggered);
    await audio.startAlarm(triggered);
    service.invoke('alarm_triggered', {'alarmId': triggered.id});
  }

  service.on('stop_service').listen((_) async {
    timeCheckTimer?.cancel();
    await positionSub?.cancel();
    await audio.dispose();
    await service.stopSelf();
  });

  service.on('stop_alarm_audio').listen((_) async {
    await audio.stopAlarm();
    await notifications.cancelAlarmNotification();
  });

  timeCheckTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
    final activeId = await storage.getRingingAlarmId(reload: true);
    if (activeId != null) return;

    final alarms = await storage.loadAlarms(reload: true);
    if (alarms.isEmpty) return;

    final res = TimeAlarmEvaluator.evaluate(
      alarms: alarms,
      now: DateTime.now(),
    );
    if (res.hasChanges) {
      await storage.saveAlarms(res.updatedAlarms);
    }
    if (res.triggeredAlarm != null) {
      await triggerInBg(res.triggeredAlarm);
    }
  });

  try {
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.always ||
        perm == LocationPermission.whileInUse) {
      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 20,
      );

      positionSub =
          Geolocator.getPositionStream(locationSettings: locationSettings)
              .listen(
        (position) async {
          final alarms = await storage.loadAlarms(reload: true);
          if (alarms.isEmpty) return;

          final result = GeofenceEvaluator.evaluate(
            alarms: alarms,
            latitude: position.latitude,
            longitude: position.longitude,
            now: DateTime.now(),
          );

          if (result.hasChanges) {
            await storage.saveAlarms(result.updatedAlarms);
          }

          service.invoke('position_update', {
            'latitude': position.latitude,
            'longitude': position.longitude,
          });

          final triggered = result.triggeredAlarm;
          if (triggered != null) {
            await triggerInBg(triggered);
          }
        },
        onError: (_) {},
      );
    }
  } catch (_) {}
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();
  return true;
}

class GeofenceService {
  final FlutterBackgroundService _service = FlutterBackgroundService();
  bool _configured = false;

  Future<void> initialize() async {
    if (_configured) return;
    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onBackgroundServiceStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: NotificationService.trackingChannelId,
        initialNotificationTitle: 'Galarmy Radar Active',
        initialNotificationContent:
            'Monitoring your location and scheduled alarms.',
        foregroundServiceNotificationId:
            NotificationService.trackingNotificationId,
        foregroundServiceTypes: [
          AndroidForegroundType.location,
          AndroidForegroundType.mediaPlayback,
        ],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onBackgroundServiceStart,
        onBackground: onIosBackground,
      ),
    );
    _configured = true;
  }

  Future<bool> isRunning() => _service.isRunning();

  Future<void> startMonitoring() async {
    await initialize();
    final running = await _service.isRunning();
    if (!running) {
      await _service.startService();
    }
  }

  Future<void> stopMonitoring() async {
    final running = await _service.isRunning();
    if (running) {
      _service.invoke('stop_service');
    }
  }

  void stopBackgroundAudio() {
    _service.invoke('stop_alarm_audio');
  }

  Stream<Map<String, dynamic>?> get onAlarmTriggered =>
      _service.on('alarm_triggered');

  Stream<Map<String, dynamic>?> get onPositionUpdate =>
      _service.on('position_update');
}
