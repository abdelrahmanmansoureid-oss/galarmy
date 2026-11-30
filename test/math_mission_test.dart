import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/models/mission_config.dart';
import 'package:galarmy/widgets/missions/math_mission_widget.dart';

void main() {
  test('MathProblemGenerator produces valid non-negative problems', () {
    final rng = math.Random(42);
    for (final diff in MathDifficulty.values) {
      for (var i = 0; i < 20; i++) {
        final p = MathProblemGenerator.generate(diff, random: rng);
        expect(p.expression, isNotEmpty);
        expect(p.answer, greaterThanOrEqualTo(0));
      }
    }
  });

  testWidgets('MathMissionWidget completes when solved via keypad',
      (tester) async {
    var completed = false;
    const config = MissionConfig(
      id: 'm1',
      type: MissionType.math,
      mathDifficulty: MathDifficulty.easy,
      mathCount: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathMissionWidget(
            config: config,
            onComplete: () => completed = true,
          ),
        ),
      ),
    );

    // Read the displayed expression and compute its answer.
    final exprFinder = find.byWidgetPredicate(
      (w) => w is Text && (w.data?.contains('+') == true || w.data?.contains('-') == true),
    );
    final exprText = tester.widget<Text>(exprFinder.first).data!;
    final parts = exprText.split(' ');
    final a = int.parse(parts[0]);
    final op = parts[1];
    final b = int.parse(parts[2]);
    final answer = op == '+' ? a + b : a - b;

    for (final ch in answer.toString().split('')) {
      await tester.tap(
        find.descendant(
          of: find.byType(ElevatedButton),
          matching: find.text(ch),
        ),
      );
      await tester.pump();
    }
    await tester.tap(find.text('Check Answer'));
    await tester.pump();

    expect(completed, isTrue);
  });
}
