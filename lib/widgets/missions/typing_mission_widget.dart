import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/mission_config.dart';
import '../../theme/app_theme.dart';

class TypingMissionWidget extends StatefulWidget {
  final MissionConfig config;
  final VoidCallback onComplete;

  const TypingMissionWidget({
    super.key,
    required this.config,
    required this.onComplete,
  });

  @override
  State<TypingMissionWidget> createState() => _TypingMissionWidgetState();
}

class _TypingMissionWidgetState extends State<TypingMissionWidget> {
  static const List<String> _defaultPhrasesEn = [
    'I have arrived at my destination',
    'Stay alert and check my surroundings',
    'Wake up and step off on time',
    'Focus on what matters right now',
    'Today is a brand new start',
    'Eyes open and ready to move',
  ];

  static const List<String> _defaultPhrasesAr = [
    'لقد وصلت إلى وجهتي الآن',
    'استيقظ وانتبه لمحطتك',
    'أنا مستعد للتحرك في الوقت المحدد',
    'ركز فيما يهمك الآن',
    'بداية جديدة ليوم رائع',
  ];

  final TextEditingController _controller = TextEditingController();
  List<String>? _targets;
  int _currentIndex = 0;
  String _typed = '';

  List<String> _ensureTargets(AppLocalizations l10n) {
    if (_targets != null) return _targets!;
    final custom = widget.config.customPhrase.trim();
    if (custom.isNotEmpty) {
      _targets = List.filled(widget.config.typingCount, custom);
    } else {
      final source = l10n.isArabic ? _defaultPhrasesAr : _defaultPhrasesEn;
      final pool = [...source]..shuffle(math.Random());
      _targets = List.generate(
        widget.config.typingCount,
        (i) => pool[i % pool.length],
      );
    }
    return _targets!;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _matches(String a, String b) {
    if (widget.config.caseSensitive) return a == b;
    return a.toLowerCase() == b.toLowerCase();
  }

  void _onChanged(String value, List<String> targets) {
    setState(() {
      _typed = value;
    });

    final target = targets[_currentIndex];
    if (_matches(value.trim(), target.trim())) {
      final next = _currentIndex + 1;
      if (next >= targets.length) {
        widget.onComplete();
      } else {
        setState(() {
          _currentIndex = next;
          _typed = '';
          _controller.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final targets = _ensureTargets(l10n);
    final target = targets[_currentIndex];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${l10n.t('phrase')} ${_currentIndex + 1} ${l10n.t('of')} ${targets.length}'
          '${widget.config.caseSensitive ? ' (${l10n.t('case_sensitive')})' : ''}',
          style: TextStyle(
            color: AppTheme.textSecondaryOf(context),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.surfaceOf(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderOf(context)),
          ),
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: const TextStyle(
                fontSize: 20,
                height: 1.4,
                fontWeight: FontWeight.w700,
              ),
              children: List.generate(target.length, (i) {
                final targetChar = target[i];
                Color color = AppTheme.textSecondaryOf(context);
                if (i < _typed.length) {
                  color = _matches(_typed[i], targetChar)
                      ? AppTheme.radarGreen
                      : Colors.redAccent;
                }
                return TextSpan(
                  text: targetChar,
                  style: TextStyle(color: color),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          onChanged: (v) => _onChanged(v, targets),
          autocorrect: false,
          enableSuggestions: false,
          enableInteractiveSelection: false,
          autofocus: true,
          style: TextStyle(
            fontSize: 17,
            color: AppTheme.textPrimaryOf(context),
          ),
          decoration: InputDecoration(
            hintText: l10n.t('type_hint'),
            prefixIcon: const Icon(Icons.keyboard_alt_rounded),
          ),
        ),
      ],
    );
  }
}
