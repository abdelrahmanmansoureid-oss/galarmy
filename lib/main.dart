import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'l10n/app_localizations.dart';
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
    const app = _GalarmyMaterialApp();

    if (controller != null) {
      return ChangeNotifierProvider.value(
        value: controller!,
        child: app,
      );
    }

    return ChangeNotifierProvider(
      create: (_) => AlarmController()..initialize(),
      child: app,
    );
  }
}

class _GalarmyMaterialApp extends StatelessWidget {
  const _GalarmyMaterialApp();

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<AlarmController, ThemeMode>(
      (c) => c.themeMode,
    );
    final locale = context.select<AlarmController, Locale?>(
      (c) => c.locale,
    );

    return MaterialApp(
      title: 'Galarmy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (deviceLocale != null && deviceLocale.languageCode == 'ar') {
          return const Locale('ar');
        }
        return const Locale('en');
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final scaled = mq.textScaler.scale(1.0) * 1.10;
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(scaled.clamp(1.10, 1.45)),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const _RootGate(),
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
