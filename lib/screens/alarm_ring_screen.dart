import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    final alarm = widget.alarm;
    final hasMissions = alarm.missions.isNotEmpty;
    final currentMission =
        hasMissions ? alarm.missions[_missionIndex] : null;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.background,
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
                            AppTheme.surface,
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
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.notifications_active_rounded,
                                  color: AppTheme.accent, size: 22),
                              SizedBox(width: 8),
                              Text(
                                'ARRIVED AT DESTINATION',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                  color: AppTheme.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            alarm.label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            alarm.locationName,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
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
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(currentMission.icon,
                            size: 18, color: AppTheme.accent),
                        const SizedBox(width: 8),
                        Text(
                          'Task ${_missionIndex + 1} of ${alarm.missions.length}: ${currentMission.title}',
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
                  const Text(
                    'You entered your alarm zone!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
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
                      label: const Text(
                        'Stop Alarm',
                        style: TextStyle(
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
                        foregroundColor: AppTheme.textPrimary,
                        side: const BorderSide(color: AppTheme.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        context.read<AlarmController>().snoozeActiveAlarm();
                      },
                      icon: const Icon(Icons.snooze_rounded),
                      label: Text('Snooze for ${alarm.snoozeMinutes} min'),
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
