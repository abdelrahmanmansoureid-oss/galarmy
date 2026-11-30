import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../models/location_alarm.dart';
import '../state/alarm_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/alarm_card.dart';
import 'alarm_editor_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openEditor(
    BuildContext context, {
    LocationAlarm? existing,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlarmEditorScreen(existing: existing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AlarmController>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.radar_rounded, color: AppTheme.accent),
            SizedBox(width: 10),
            Text(
              'Galarmy',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh GPS & permissions',
            onPressed: controller.refreshPermissionStatus,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _RadarStatusBanner(controller: controller),
                const SizedBox(height: 16),
                if (controller.alarms.isEmpty)
                  _EmptyState(
                    onAdd: () => _openEditor(context),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Location Alarms (${controller.alarms.length})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  for (final alarm in controller.alarms)
                    AlarmCard(
                      alarm: alarm,
                      distanceMeters: controller.distanceTo(alarm),
                      onToggle: (val) =>
                          controller.toggleAlarm(alarm.id, val),
                      onTap: () => _openEditor(context, existing: alarm),
                      onTest: () => controller.triggerTestAlarm(alarm),
                    ),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text(
          'New Alarm',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _RadarStatusBanner extends StatelessWidget {
  final AlarmController controller;

  const _RadarStatusBanner({required this.controller});

  @override
  Widget build(BuildContext context) {
    final hasLoc = controller.hasAnyLocationPermission;
    final hasAlways = controller.hasBackgroundPermission;
    final monitoring = controller.isMonitoring;

    Color accentColor;
    IconData icon;
    String title;
    String subtitle;

    if (!controller.locationServiceEnabled) {
      accentColor = Colors.redAccent;
      icon = Icons.location_off_rounded;
      title = 'Device GPS is turned off';
      subtitle = 'Enable Location Services so Galarmy can detect arrivals.';
    } else if (!hasLoc) {
      accentColor = AppTheme.radarAmber;
      icon = Icons.security_rounded;
      title = 'Location & Alarm permissions needed';
      subtitle =
          'Grant "Always Allow" location and notifications for reliable alarms.';
    } else if (!hasAlways) {
      accentColor = AppTheme.radarAmber;
      icon = Icons.gps_not_fixed_rounded;
      title = monitoring ? 'Radar active (foreground only)' : 'Background location recommended';
      subtitle =
          'Switch location permission to "Always" so alarms trigger when screen is locked.';
    } else if (monitoring) {
      accentColor = AppTheme.radarGreen;
      icon = Icons.radar_rounded;
      title = 'Location Radar Active';
      subtitle = controller.currentPosition != null
          ? 'Tracking GPS (${controller.currentPosition!.latitude.toStringAsFixed(4)}, ${controller.currentPosition!.longitude.toStringAsFixed(4)})'
          : 'Monitoring enabled zones in background.';
    } else {
      accentColor = AppTheme.textSecondary;
      icon = Icons.pause_circle_outline_rounded;
      title = 'Radar Idle';
      subtitle = 'Enable a location alarm below to start monitoring.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: accentColor.withValues(alpha: 0.16),
                child: Icon(icon, color: accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!hasAlways || !controller.locationServiceEnabled) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (!controller.locationServiceEnabled) {
                        await Geolocator.openLocationSettings();
                      } else if (controller.permission ==
                          LocationPermission.deniedForever) {
                        await Geolocator.openAppSettings();
                      } else {
                        await controller
                            .requestLocationAndNotificationPermissions();
                      }
                    },
                    child: Text(
                      !controller.locationServiceEnabled
                          ? 'Open GPS Settings'
                          : !hasLoc
                              ? 'Enable Permissions'
                              : 'Upgrade to Always Allow',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: AppTheme.accentSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.pin_drop_rounded,
              size: 44,
              color: AppTheme.accent,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Wake up at the right place',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Set a target pin and radius on the map. When you arrive, your phone rings and vibrates until you finish your custom dismissal tasks.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Create First Location Alarm',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
