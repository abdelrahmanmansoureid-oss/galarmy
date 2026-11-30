import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/location_alarm.dart';
import '../theme/app_theme.dart';

class AlarmCard extends StatelessWidget {
  final LocationAlarm alarm;
  final double? distanceMeters;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final VoidCallback onTest;

  const AlarmCard({
    super.key,
    required this.alarm,
    required this.distanceMeters,
    required this.onToggle,
    required this.onTap,
    required this.onTest,
  });

  String _formatDistance(double meters, AppLocalizations l10n) {
    if (meters <= alarm.radiusMeters) {
      return '${l10n.t('inside_zone')} (${meters.round()} m)';
    }
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km ${l10n.t('away')}';
    }
    return '${meters.round()} m ${l10n.t('away')}';
  }

  String? _formatNextRing(AppLocalizations l10n) {
    final next = alarm.nextTimeTrigger(DateTime.now());
    if (next == null) return null;
    final diff = next.difference(DateTime.now());
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final mins = diff.inMinutes % 60;
    if (days > 0) {
      return '${l10n.t('rings_in')} ${days}d ${hours}h';
    }
    if (hours > 0) {
      return '${l10n.t('rings_in')} ${hours}h ${mins}m';
    }
    final displayMins = mins < 1 ? 1 : mins;
    return '${l10n.t('rings_in')} ${displayMins}m';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isTime = alarm.isTimeAlarm;
    final isInside =
        !isTime && distanceMeters != null && distanceMeters! <= alarm.radiusMeters;
    final nextRingText = isTime ? _formatNextRing(l10n) : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: alarm.isEnabled
                          ? (isInside
                              ? AppTheme.radarGreen.withValues(alpha: 0.16)
                              : AppTheme.accentSoft)
                          : AppTheme.elevatedOf(context),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isTime ? Icons.alarm_rounded : Icons.location_on_rounded,
                      color: alarm.isEnabled
                          ? (isInside ? AppTheme.radarGreen : AppTheme.accent)
                          : AppTheme.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alarm.label,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: alarm.isEnabled
                                ? AppTheme.textPrimaryOf(context)
                                : AppTheme.textSecondaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (isTime)
                          Text(
                            alarm.formattedTime,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: alarm.isEnabled
                                  ? AppTheme.accent
                                  : AppTheme.textSecondaryOf(context),
                            ),
                          )
                        else
                          Text(
                            alarm.locationName.isNotEmpty
                                ? alarm.locationName
                                : '${alarm.latitude.toStringAsFixed(4)}, ${alarm.longitude.toStringAsFixed(4)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondaryOf(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Switch(
                    value: alarm.isEnabled,
                    onChanged: onToggle,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (isTime) ...[
                    _Badge(
                      icon: Icons.schedule_rounded,
                      text: l10n.t('by_time'),
                    ),
                    if (nextRingText != null)
                      _Badge(
                        icon: Icons.notifications_active_outlined,
                        text: nextRingText,
                        highlight: alarm.isEnabled,
                      ),
                  ] else ...[
                    _Badge(
                      icon: Icons.radar_rounded,
                      text: '${l10n.t('radius')} ${alarm.formattedRadius}',
                    ),
                    if (distanceMeters != null)
                      _Badge(
                        icon: Icons.near_me_rounded,
                        text: _formatDistance(distanceMeters!, l10n),
                        highlight: isInside && alarm.isEnabled,
                      ),
                  ],
                  _Badge(
                    icon: Icons.calendar_today_rounded,
                    text: alarm.localizedDaysSummary(l10n),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: alarm.missions.isEmpty
                        ? Text(
                            l10n.t('dismiss_tap'),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondaryOf(context),
                            ),
                          )
                        : Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: alarm.missions
                                .map(
                                  (m) => Chip(
                                    avatar: Icon(m.icon, size: 15),
                                    label: Text(
                                      m.localizedSummary(l10n),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor:
                                        AppTheme.elevatedOf(context),
                                    side: BorderSide(
                                        color: AppTheme.borderOf(context)),
                                    padding: EdgeInsets.zero,
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  TextButton.icon(
                    onPressed: onTest,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(l10n.t('test')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool highlight;

  const _Badge({
    required this.icon,
    required this.text,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlight
            ? AppTheme.radarGreen.withValues(alpha: 0.16)
            : AppTheme.elevatedOf(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight ? AppTheme.radarGreen : AppTheme.borderOf(context),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: highlight
                ? AppTheme.radarGreen
                : AppTheme.textSecondaryOf(context),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: highlight
                  ? AppTheme.radarGreen
                  : AppTheme.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
