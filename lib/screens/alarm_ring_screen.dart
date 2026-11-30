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
                    size: 72,
                    color: AppTheme.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.t('entered_zone'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () {
                        context.read<AlarmController>().dismissActiveAlarm();
                      },
                      icon: const Icon(Icons.alarm_off_rounded),
                      label: Text(
                        l10n.t('stop_alarm'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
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
