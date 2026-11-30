import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/mission_config.dart';
import '../../theme/app_theme.dart';

class MathProblem {
  final String expression;
  final int answer;

  const MathProblem({
    required this.expression,
    required this.answer,
  });
}

class MathProblemGenerator {
  static MathProblem generate(
    MathDifficulty difficulty, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    switch (difficulty) {
      case MathDifficulty.easy:
        final a = 11 + rng.nextInt(39);
        final b = 6 + rng.nextInt(29);
        if (rng.nextBool()) {
          return MathProblem(expression: '$a + $b', answer: a + b);
        } else {
          final big = math.max(a, b);
          final small = math.min(a, b);
          return MathProblem(expression: '$big - $small', answer: big - small);
        }

      case MathDifficulty.medium:
        final a = 6 + rng.nextInt(14);
        final b = 4 + rng.nextInt(9);
        final c = 10 + rng.nextInt(40);
        if (rng.nextBool()) {
          return MathProblem(
            expression: '($a × $b) + $c',
            answer: (a * b) + c,
          );
        } else {
          final prod = a * b;
          final sub = math.min(c, prod - 1);
          return MathProblem(
            expression: '($a × $b) - $sub',
            answer: prod - sub,
          );
        }

      case MathDifficulty.hard:
        final a = 12 + rng.nextInt(18);
        final b = 6 + rng.nextInt(11);
        final c = 5 + rng.nextInt(12);
        final d = 4 + rng.nextInt(9);
        return MathProblem(
          expression: '($a × $b) + ($c × $d)',
          answer: (a * b) + (c * d),
        );
    }
  }
}

class MathMissionWidget extends StatefulWidget {
  final MissionConfig config;
  final VoidCallback onComplete;

  const MathMissionWidget({
    super.key,
    required this.config,
    required this.onComplete,
  });

  @override
  State<MathMissionWidget> createState() => _MathMissionWidgetState();
}

class _MathMissionWidgetState extends State<MathMissionWidget> {
  late int _solved;
  late MathProblem _problem;
  String _input = '';
  bool _wrongFlash = false;

  @override
  void initState() {
    super.initState();
    _solved = 0;
    _problem = MathProblemGenerator.generate(widget.config.mathDifficulty);
  }

  void _appendDigit(String digit) {
    if (_input.length >= 6) return;
    setState(() {
      _wrongFlash = false;
      _input += digit;
    });
  }

  void _backspace() {
    if (_input.isEmpty) return;
    setState(() {
      _wrongFlash = false;
      _input = _input.substring(0, _input.length - 1);
    });
  }

  void _clear() {
    setState(() {
      _wrongFlash = false;
      _input = '';
    });
  }

  void _submit() {
    final parsed = int.tryParse(_input);
    if (parsed == null) return;

    if (parsed == _problem.answer) {
      final nextSolved = _solved + 1;
      if (nextSolved >= widget.config.mathCount) {
        widget.onComplete();
      } else {
        setState(() {
          _solved = nextSolved;
          _input = '';
          _wrongFlash = false;
          _problem =
              MathProblemGenerator.generate(widget.config.mathDifficulty);
        });
      }
    } else {
      setState(() {
        _wrongFlash = true;
        _input = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${l10n.t('problem')} ${_solved + 1} ${l10n.t('of')} ${widget.config.mathCount}',
          style: TextStyle(
            color: AppTheme.textSecondaryOf(context),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceOf(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _wrongFlash ? Colors.redAccent : AppTheme.borderOf(context),
              width: _wrongFlash ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  _problem.expression,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimaryOf(context),
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: 180,
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.elevatedOf(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _input.isEmpty ? '?' : _input,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: _input.isEmpty
                        ? AppTheme.textSecondaryOf(context)
                        : AppTheme.accent,
                  ),
                ),
              ),
              if (_wrongFlash) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.t('wrong_answer'),
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildKeypad(l10n),
      ],
    );
  }

  Widget _buildKeypad(AppLocalizations l10n) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['C', '0', '⌫'],
    ];

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  for (final key in row)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.elevatedOf(context),
                              foregroundColor: AppTheme.textPrimaryOf(context),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            onPressed: () {
                              if (key == 'C') {
                                _clear();
                              } else if (key == '⌫') {
                                _backspace();
                              } else {
                                _appendDigit(key);
                              }
                            },
                            child: Text(
                              key,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _input.isEmpty ? null : _submit,
              child: Text(
                l10n.t('check_answer'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
