import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/main.dart';
import 'package:galarmy/state/alarm_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('GalarmyApp renders home screen empty state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = AlarmController();

    await tester.pumpWidget(GalarmyApp(controller: controller));
    await tester.runAsync(() => controller.initialize());
    await tester.pumpAndSettle();

    expect(find.text('Galarmy'), findsOneWidget);
    expect(find.text('Create First Location Alarm'), findsOneWidget);
  });
}
