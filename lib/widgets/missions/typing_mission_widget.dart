import 'dart:math' as math;

import 'package:flutter/material.dart';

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
  static const List<String> _defaultPhrases = [
    'I have arrived at my destination',
    'Stay alert and check my surroundings',
    'Wake up and step off on time',
    'Focus on what matters right now',
    'Today is a brand new start',
    'Eyes open and ready to move',
  ];

  final TextEditingController _controller = TextEditingController();
  late final List<String> _targets;
  int _currentIndex = 0;
  String _typed = '';

  @override
  void initState() {
    super.initState();
    final custom = widget.config.customPhrase.trim();
    if (custom.isNotEmpty) {
      _targets = List.filled(widget.config.typingCount, custom);
    } else {
      final pool = [..._defaultPhrases]..shuffle(math.Random());
      _targets = List.generate(
        widget.config.typingCount,
        (i) => pool[i % pool.length],
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _target => _targets[_currentIndex];

  bool _matches(String a, String b) {
    if (widget.config.caseSensitive) return a == b;
    return a.toLowerCase() == b.toLowerCase();
  }

  void _onChanged(String value) {
    setState(() {
      _typed = value;
    });

    if (_matches(value.trim(), _target.trim())) {
      final next = _currentIndex + 1;
      if (next >= _targets.length) {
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Phrase ${_currentIndex + 1} of ${_targets.length}'
          '${widget.config.caseSensitive ? ' (case sensitive)' : ''}',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.border),
          ),
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: const TextStyle(
                fontSize: 20,
                height: 1.4,
                fontWeight: FontWeight.w700,
              ),
              children: List.generate(_target.length, (i) {
                final targetChar = _target[i];
                Color color = AppTheme.textSecondary;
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
          onChanged: _onChanged,
          autocorrect: false,
          enableSuggestions: false,
          enableInteractiveSelection: false,
          autofocus: true,
          style: const TextStyle(
            fontSize: 17,
            color: AppTheme.textPrimary,
          ),
          decoration: const InputDecoration(
            hintText: 'Type the exact phrase above...',
            prefixIcon: Icon(Icons.keyboard_alt_rounded),
          ),
        ),
      ],
    );
  }
}
