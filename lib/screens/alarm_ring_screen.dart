import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/location_alarm.dart';
import '../models/mission_config.dart';
import '../state/alarm_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/missions/math_mission_widget.dart';
import '../widgets/missions/memory_mission_widget.dart';
import '../widgets/missions/shake_mission_widget.dart';
import '../widgets/missions/typing_mission_widget.dart';

class AlarmRingScreen extends StatefulWidget {
  final LocationAlarm alarm;

  const AlarmRingScreen({super.key, required this.alarm});

  @override
  State<AlarmRingScreen> createState() => _AlarmRingScreenState();
}

class _AlarmRingScreenState extends State<AlarmRingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  int _missionIndex = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _onCurrentMissionCompleted() {
    final total = widget.alarm.missions.length;
    if (_missionIndex + 1 >= total) {
      context.read<AlarmController>().dismissActiveAlarm();
    } else {
      setState(() {
        _missionIndex++;
      });
    }
  }

  Widget _buildMissionWidget(MissionConfig mission) {
    final key = ValueKey('${mission.id}_$_missionIndex');
    switch (mission.type) {
      case MissionType.math:
        return MathMissionWidget(
          key: key,
          config: mission,
          onComplete: _onCurrentMissionCompleted,
        );
      case MissionType.shake:
        return ShakeMissionWidget(
          key: key,
          config: mission,
          onComplete: _onCurrentMissionCompleted,
        );
      case MissionType.typing:
        return TypingMissionWidget(
          key: key,
          config: mission,
          onComplete: _onCurrentMissionCompleted,
        );
      case MissionType.memory:
        return MemoryMissionWidget(
          key: key,
          config: mission,
          onComplete: _onCurrentMissionCompleted,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alarm = widget.alarm;
    final hasMissions = alarm.missions.isNotEmpty;
    final currentMission =
        hasMissions ? alarm.missions[_missionIndex] : null;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.bgOf(context),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    final glow = 0.2 + (_pulseController.value * 0.35);
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.accent.withValues(alpha: glow),
                            AppTheme.surfaceOf(context),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppTheme.accent.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.notifications_active_rounded,
                                  color: AppTheme.accent, size: 22),
                              const SizedBox(width: 8),
                              Text(
                                alarm.isTimeAlarm
                                    ? l10n.t('time_alarm_header')
                                    : l10n.t('arrived_header'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: AppTheme.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (alarm.isTimeAlarm) ...[
                            Text(
                              alarm.formattedTime,
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text(
                            alarm.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            alarm.isTimeAlarm
                                ? l10n.t('time_to_ring')
                                : alarm.locationName,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondaryOf(context),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                // iOS: show a persistent notice since Apple does not allow
                // apps to programmatically set system volume on iOS 7+.
                if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.orange.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      l10n.t('ios_volume_warning'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                if (hasMissions && currentMission != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.elevatedOf(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderOf(context)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(currentMission.icon,
                            size: 18, color: AppTheme.accent),
                        const SizedBox(width: 8),
                        Text(
                          '${l10n.t('task_progress')} ${_missionIndex + 1} ${l10n.t('of')} ${alarm.missions.length}: ${currentMission.localizedTitle(l10n)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: _buildMissionWidget(currentMission),
                      ),
                    ),
                  ),
                ] else ...[
                  const Spacer(),
                  const Icon(
                    Icons.alarm_on_rounded,
                    size: 76,
                    color: AppTheme.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    alarm.isTimeAlarm
                        ? l10n.t('time_to_ring')
                        : l10n.t('entered_zone'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 32),
                  _SwipeToStopBar(
                    label: l10n.t('swipe_to_stop'),
                    onConfirmed: () {
                      context.read<AlarmController>().dismissActiveAlarm();
                    },
                  ),
                  const Spacer(),
                ],
                if (alarm.allowSnooze) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimaryOf(context),
                        side: BorderSide(color: AppTheme.borderOf(context)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        context.read<AlarmController>().snoozeActiveAlarm();
                      },
                      icon: const Icon(Icons.snooze_rounded),
                      label: Text(
                        '${l10n.t('snooze_for')} ${alarm.snoozeMinutes} ${l10n.t('minutes')}',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeToStopBar extends StatefulWidget {
  final String label;
  final VoidCallback onConfirmed;

  const _SwipeToStopBar({
    required this.label,
    required this.onConfirmed,
  });

  @override
  State<_SwipeToStopBar> createState() => _SwipeToStopBarState();
}

class _SwipeToStopBarState extends State<_SwipeToStopBar> {
  double _dragOffset = 0;
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    const double height = 66;
    const double thumbSize = 54;
    const double padding = 6;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTravel =
            (constraints.maxWidth - thumbSize - padding * 2).clamp(1.0, 1000.0);
        final progress = (_dragOffset / maxTravel).clamp(0.0, 1.0);

        return Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppTheme.elevatedOf(context),
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(
              color: Color.lerp(
                    AppTheme.borderOf(context),
                    AppTheme.accent,
                    progress,
                  ) ??
                  AppTheme.accent,
              width: 1.5,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Fill progress bar
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(height / 2),
                  child: Align(
                    alignment:
                        isRtl ? Alignment.centerRight : Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor:
                          ((_dragOffset + thumbSize + padding) /
                                  constraints.maxWidth)
                              .clamp(0.0, 1.0),
                      child: Container(
                        color: AppTheme.accent.withValues(alpha: 0.22),
                      ),
                    ),
                  ),
                ),
              ),
              Opacity(
                opacity: (1.0 - progress * 1.4).clamp(0.15, 1.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isRtl
                          ? Icons.keyboard_double_arrow_left_rounded
                          : Icons.keyboard_double_arrow_right_rounded,
                      color: AppTheme.accent,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: isRtl ? null : padding + _dragOffset,
                right: isRtl ? padding + _dragOffset : null,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    if (_confirmed) return;
                    final delta = isRtl ? -details.delta.dx : details.delta.dx;
                    setState(() {
                      _dragOffset = (_dragOffset + delta).clamp(0.0, maxTravel);
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    if (_confirmed) return;
                    if (_dragOffset >= maxTravel * 0.82) {
                      setState(() {
                        _confirmed = true;
                        _dragOffset = maxTravel;
                      });
                      widget.onConfirmed();
                    } else {
                      setState(() => _dragOffset = 0);
                    }
                  },
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: const BoxDecoration(
                      color: AppTheme.accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.alarm_off_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
