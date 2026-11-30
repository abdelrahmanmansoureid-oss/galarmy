import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/location_alarm.dart';
import 'screens/alarm_ring_screen.dart';
import 'screens/home_screen.dart';
import 'state/alarm_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GalarmyApp());
}

class GalarmyApp extends StatelessWidget {
  final AlarmController? controller;

  const GalarmyApp({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    final child = MaterialApp(
      title: 'Galarmy — Location Alarm',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const _RootGate(),
    );

    if (controller != null) {
      return ChangeNotifierProvider.value(
        value: controller!,
        child: child,
      );
    }

    return ChangeNotifierProvider(
      create: (_) => AlarmController()..initialize(),
      child: child,
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final activeAlarm = context.select<AlarmController, LocationAlarm?>(
      (c) => c.activeRingingAlarm,
    );

    if (activeAlarm != null) {
      return AlarmRingScreen(alarm: activeAlarm);
    }

    return const HomeScreen();
  }
}
