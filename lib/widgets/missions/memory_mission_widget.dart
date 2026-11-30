import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/mission_config.dart';
import '../../theme/app_theme.dart';

class MemoryMissionWidget extends StatefulWidget {
  final MissionConfig config;
  final VoidCallback onComplete;

  const MemoryMissionWidget({
    super.key,
    required this.config,
    required this.onComplete,
  });

  @override
  State<MemoryMissionWidget> createState() => _MemoryMissionWidgetState();
}

class _MemoryMissionWidgetState extends State<MemoryMissionWidget> {
  final math.Random _rng = math.Random();
  Timer? _previewTimer;

  int _round = 0;
  Set<int> _pattern = {};
  Set<int> _selected = {};
  int? _wrongTile;
  bool _isShowingPattern = true;

  int get _gridSize => widget.config.memoryGridSize.clamp(3, 4);
  int get _tileCount => _gridSize * _gridSize;
  int get _patternLength => _gridSize == 3 ? 4 : 6;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  void _startRound() {
    _previewTimer?.cancel();
    final indices = List<int>.generate(_tileCount, (i) => i)..shuffle(_rng);
    setState(() {
      _pattern = indices.take(_patternLength).toSet();
      _selected = {};
      _wrongTile = null;
      _isShowingPattern = true;
    });

    _previewTimer = Timer(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      setState(() {
        _isShowingPattern = false;
      });
    });
  }

  void _tapTile(int index) {
    if (_isShowingPattern) return;
    if (_selected.contains(index)) return;

    if (_pattern.contains(index)) {
      final nextSelected = {..._selected, index};
      setState(() {
        _selected = nextSelected;
        _wrongTile = null;
      });

      if (nextSelected.length == _pattern.length) {
        final nextRound = _round + 1;
        if (nextRound >= widget.config.memoryRounds) {
          widget.onComplete();
        } else {
          setState(() => _round = nextRound);
          Future.delayed(const Duration(milliseconds: 350), () {
            if (mounted) _startRound();
          });
        }
      }
    } else {
      setState(() {
        _wrongTile = index;
      });
      Future.delayed(const Duration(milliseconds: 650), () {
        if (mounted) _startRound();
      });
    }
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${l10n.t('round')} ${_round + 1} ${l10n.t('of')} ${widget.config.memoryRounds}',
          style: TextStyle(
            color: AppTheme.textSecondaryOf(context),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _isShowingPattern
              ? l10n.t('memorize_tiles')
              : '${l10n.t('tap_tiles')} (${_selected.length}/$_patternLength)',
          style: TextStyle(
            color: _isShowingPattern
                ? AppTheme.radarAmber
                : AppTheme.textPrimaryOf(context),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _gridSize,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: _tileCount,
            itemBuilder: (context, index) {
              final isTarget = _pattern.contains(index);
              final isSelected = _selected.contains(index);
              final isWrong = _wrongTile == index;

              Color color = AppTheme.elevatedOf(context);
              if (_isShowingPattern && isTarget) {
                color = AppTheme.accent;
              } else if (isSelected) {
                color = AppTheme.radarGreen;
              } else if (isWrong) {
                color = Colors.redAccent;
              }

              return GestureDetector(
                onTap: () => _tapTile(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (_isShowingPattern && isTarget) || isSelected
                          ? Colors.white24
                          : AppTheme.borderOf(context),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
