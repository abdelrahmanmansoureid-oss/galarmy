import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/location_alarm.dart';

class NotificationService {
  static const String trackingChannelId = 'galarmy_tracking_channel';
  static const String alarmChannelId = 'galarmy_alarm_channel';
  static const int trackingNotificationId = 9001;
  static const int alarmNotificationId = 9002;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _tappedAlarmController =
      StreamController<String>.broadcast();

  Stream<String> get onAlarmNotificationTap => _tappedAlarmController.stream;

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        requestCriticalPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {
          final payload = details.payload;
          if (payload != null && payload.isNotEmpty) {
            _tappedAlarmController.add(payload);
          }
        },
      );

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            trackingChannelId,
            'Location Radar',
            description:
                'Keeps location-based alarms active while you travel.',
            importance: Importance.low,
            playSound: false,
            enableVibration: false,
          ),
        );

        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            alarmChannelId,
            'Location Alarms',
            description:
                'Full-screen alarm alerts when you enter an alarm zone.',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 700, 300, 700]),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      }

      _initialized = true;
    } catch (_) {
      // Safe fallback in headless widget tests or unsupported platforms.
    }
  }

  Future<void> requestPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestFullScreenIntentPermission();

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await iosPlugin?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
      critical: true,
    );
  }

  Future<void> showAlarmNotification(LocationAlarm alarm) async {
    await initialize();

    final androidDetails = AndroidNotificationDetails(
      alarmChannelId,
      'Location Alarms',
      channelDescription: 'Alerts when entering your target alarm zone.',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      ongoing: true,
      autoCancel: false,
      visibility: NotificationVisibility.public,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      vibrationPattern: alarm.vibrate
          ? Int64List.fromList([0, 700, 300, 700, 300])
          : null,
      enableVibration: alarm.vibrate,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final title = alarm.isTimeAlarm
        ? '⏰ ${alarm.formattedTime} · ${alarm.label}'
        : '📍 Arrived: ${alarm.label}';
    final body = alarm.isTimeAlarm
        ? (alarm.missions.isEmpty
            ? 'Time alarm ringing. Tap to dismiss.'
            : 'Complete ${alarm.missions.length} task(s) to stop!')
        : (alarm.missions.isEmpty
            ? 'You entered ${alarm.locationName}. Tap to dismiss.'
            : 'You entered ${alarm.locationName}. Complete ${alarm.missions.length} task(s) to stop!');

    await _plugin.show(
      alarmNotificationId,
      title,
      body,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: alarm.id,
    );
  }

  Future<void> cancelAlarmNotification() async {
    await _plugin.cancel(alarmNotificationId);
  }

  void dispose() {
    _tappedAlarmController.close();
  }
}
