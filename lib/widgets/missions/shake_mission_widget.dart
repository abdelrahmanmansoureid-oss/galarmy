import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../l10n/app_localizations.dart';
import '../../models/mission_config.dart';
import '../../theme/app_theme.dart';

class ShakeMissionWidget extends StatefulWidget {
  final MissionConfig config;
  final VoidCallback onComplete;

  const ShakeMissionWidget({
    super.key,
    required this.config,
    required this.onComplete,
  });

  @override
  State<ShakeMissionWidget> createState() => _ShakeMissionWidgetState();
}

class _ShakeMissionWidgetState extends State<ShakeMissionWidget> {
  StreamSubscription<UserAccelerometerEvent>? _sub;
  int _shakes = 0;
  double _currentForce = 0;
  DateTime _lastShakeAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _sensorUnavailable = false;
  bool _completed = false;

  double get _threshold {
    switch (widget.config.shakeSensitivity) {
      case ShakeSensitivity.light:
        return 6.5;
      case ShakeSensitivity.normal:
        return 11.5;
      case ShakeSensitivity.hard:
        return 17.5;
    }
  }

  @override
  void initState() {
    super.initState();
    _listenToAccelerometer();
  }

  void _listenToAccelerometer() {
    try {
      _sub = userAccelerometerEventStream().listen(
        (event) {
          if (_completed) return;
          final magnitude = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          final now = DateTime.now();
          if (mounted) {
            setState(() {
              _currentForce = magnitude;
            });
          }
          if (magnitude >= _threshold &&
              now.difference(_lastShakeAt).inMilliseconds >= 180) {
            _lastShakeAt = now;
            _incrementShake();
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() => _sensorUnavailable = true);
          }
        },
      );
    } catch (_) {
      _sensorUnavailable = true;
    }
  }

  void _incrementShake() {
    if (_completed) return;
    final next = _shakes + 1;
    setState(() {
      _shakes = next;
    });
    if (next >= widget.config.shakeTarget) {
      _completed = true;
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final target = widget.config.shakeTarget;
    final progress = (_shakes / target).clamp(0.0, 1.0);
    final forceRatio = (_currentForce / (_threshold * 1.5)).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${l10n.t('shake_instruction')} (${l10n.t(widget.config.shakeSensitivity.name)})',
          style: TextStyle(
            color: AppTheme.textSecondaryOf(context),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: 190,
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 180,
                height: 180,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 14,
                  backgroundColor: AppTheme.elevatedOf(context),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppTheme.accent),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.vibration_rounded,
                    size: 38,
                    color: AppTheme.accent,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_shakes / $target',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimaryOf(context),
                    ),
                  ),
                  Text(
                    l10n.t('shakes_left'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondaryOf(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: forceRatio,
            minHeight: 10,
            backgroundColor: AppTheme.elevatedOf(context),
            valueColor: AlwaysStoppedAnimation<Color>(
              _currentForce >= _threshold
                  ? AppTheme.radarGreen
                  : AppTheme.radarAmber,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.t('shake_meter'),
          style: TextStyle(
              fontSize: 12, color: AppTheme.textSecondaryOf(context)),
        ),
        if (_sensorUnavailable || kDebugMode) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _incrementShake,
            icon: const Icon(Icons.touch_app_rounded),
            label: Text(
              _sensorUnavailable
                  ? l10n.t('no_accel')
                  : l10n.t('sim_shake'),
            ),
          ),
        ],
      ],
    );
  }
}
