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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isInside =
        distanceMeters != null && distanceMeters! <= alarm.radiusMeters;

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
                      Icons.location_on_rounded,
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
                  _Badge(
                    icon: Icons.radar_rounded,
                    text: '${l10n.t('radius')} ${alarm.formattedRadius}',
                  ),
                  _Badge(
                    icon: Icons.calendar_today_rounded,
                    text: alarm.localizedDaysSummary(l10n),
                  ),
                  if (distanceMeters != null)
                    _Badge(
                      icon: Icons.near_me_rounded,
                      text: _formatDistance(distanceMeters!, l10n),
                      highlight: isInside && alarm.isEnabled,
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
