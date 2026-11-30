import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/l10n/app_localizations.dart';
import 'package:galarmy/models/app_settings.dart';
import 'package:galarmy/models/location_alarm.dart';
import 'package:galarmy/screens/settings_screen.dart';
import 'package:galarmy/state/alarm_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AppSettings serializes themeMode and languageCode', () {
    const defaults = AppSettings();
    expect(defaults.themeMode, ThemeMode.system);
    expect(defaults.languageCode, 'system');
    expect(defaults.locale, isNull);

    final custom = defaults.copyWith(
      themeMode: ThemeMode.light,
      languageCode: 'ar',
      autoSyncGoogle: false,
    );
    final decoded = AppSettings.fromJson(custom.toJson());
    expect(decoded.themeMode, ThemeMode.light);
    expect(decoded.languageCode, 'ar');
    expect(decoded.locale, const Locale('ar'));
    expect(decoded.autoSyncGoogle, isFalse);
  });

  test('LocationAlarm serializes custom ringtone fields', () {
    const alarm = LocationAlarm(
      id: 'c1',
      label: 'Station',
      locationName: 'Cairo Station',
      latitude: 30.0626,
      longitude: 31.2497,
      sound: AlarmSound.custom,
      customSoundPath: '/data/ringtones/wake.mp3',
      customSoundName: 'wake.mp3',
    );
    final decoded = LocationAlarm.fromJson(alarm.toJson());
    expect(decoded.sound, AlarmSound.custom);
    expect(decoded.customSoundPath, '/data/ringtones/wake.mp3');
    expect(decoded.customSoundName, 'wake.mp3');
  });

  test('AppLocalizations translates English and Arabic', () {
    const en = AppLocalizations(Locale('en'));
    const ar = AppLocalizations(Locale('ar'));
    expect(en.t('app_name'), 'Galarmy');
    expect(ar.t('app_name'), 'جالارمي');
    expect(ar.isArabic, isTrue);
  });

  testWidgets('SettingsScreen switches language to Arabic', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = AlarmController();
    await tester.runAsync(() => controller.initialize());

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          locale: controller.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [AppLocalizations.delegate],
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(controller.languageSetting, 'ar');
    expect(controller.locale?.languageCode, 'ar');
  });
}
