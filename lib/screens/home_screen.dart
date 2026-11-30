import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/location_alarm.dart';
import '../state/alarm_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/alarm_card.dart';
import 'alarm_editor_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<AlarmController>().refreshPermissionStatus();
    }
  }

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
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/galarmy_logo.jpg',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              l10n.t('app_name'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.t('refresh_gps'),
            onPressed: controller.refreshPermissionStatus,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: l10n.t('settings'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings_rounded),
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
                      '${l10n.t('alarms_list')} (${controller.alarms.length})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondaryOf(context),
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
        label: Text(
          l10n.t('new_alarm'),
          style: const TextStyle(fontWeight: FontWeight.w700),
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
    final l10n = AppLocalizations.of(context);
    final hasLoc = controller.hasAnyLocationPermission;
    final gpsOn = controller.locationServiceEnabled;
    final monitoring = controller.isMonitoring;
    final needsLocation =
        controller.hasAnyEnabledLocationAlarm || controller.alarms.isEmpty;

    // Warning disappears completely as soon as GPS is on and location permission is allowed,
    // or when only time-based alarms are active.
    final needsAction = needsLocation && (!gpsOn || !hasLoc);

    Color accentColor;
    IconData icon;
    String title;
    String subtitle;

    if (needsLocation && !gpsOn) {
      accentColor = Colors.redAccent;
      icon = Icons.location_off_rounded;
      title = l10n.t('gps_off_title');
      subtitle = l10n.t('gps_off_sub');
    } else if (needsLocation && !hasLoc) {
      accentColor = AppTheme.radarAmber;
      icon = Icons.security_rounded;
      title = l10n.t('perm_needed_title');
      subtitle = l10n.t('perm_needed_sub');
    } else if (controller.hasAnyEnabledLocationAlarm &&
        (monitoring || hasLoc)) {
      accentColor = AppTheme.radarGreen;
      icon = Icons.radar_rounded;
      title = l10n.t('radar_active_title');
      subtitle = controller.currentPosition != null
          ? '${controller.currentPosition!.latitude.toStringAsFixed(4)}, ${controller.currentPosition!.longitude.toStringAsFixed(4)}'
          : l10n.t('radar_active_sub_ready');
    } else if (controller.hasAnyEnabledTimeAlarm) {
      accentColor = AppTheme.radarGreen;
      icon = Icons.alarm_on_rounded;
      title = l10n.t('time_radar_active');
      subtitle = l10n.t('time_radar_sub');
    } else {
      accentColor = AppTheme.radarGreen;
      icon = Icons.check_circle_outline_rounded;
      title = l10n.t('radar_idle_title');
      subtitle = l10n.t('radar_idle_sub');
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceOf(context),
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
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (needsAction) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  if (!gpsOn) {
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
                  !gpsOn
                      ? l10n.t('open_gps_settings')
                      : l10n.t('enable_permissions'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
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
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surfaceOf(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderOf(context)),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/images/galarmy_logo.jpg',
              width: 84,
              height: 84,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.t('empty_title'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.t('empty_sub'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondaryOf(context),
              height: 1.45,
            ),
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
            label: Text(
              l10n.t('create_first_alarm'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
