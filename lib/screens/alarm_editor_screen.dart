import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../l10n/app_localizations.dart';
import '../models/location_alarm.dart';
import '../models/mission_config.dart';
import '../services/alarm_audio_service.dart';
import '../state/alarm_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/mission_config_sheet.dart';
import 'map_picker_screen.dart';

class AlarmEditorScreen extends StatefulWidget {
  final LocationAlarm? existing;

  const AlarmEditorScreen({super.key, this.existing});

  @override
  State<AlarmEditorScreen> createState() => _AlarmEditorScreenState();
}

class _AlarmEditorScreenState extends State<AlarmEditorScreen> {
  final _labelController = TextEditingController();
  final AlarmAudioService _previewAudio = AlarmAudioService();

  late AlarmType _alarmType;
  late double _latitude;
  late double _longitude;
  late double _radiusMeters;
  late String _locationName;
  late TimeOfDay _timeOfDay;
  late TriggerMode _triggerMode;
  late List<int> _activeDays;
  late AlarmSound _sound;
  String? _customSoundPath;
  String? _customSoundName;
  late double _volume;
  late bool _gradualVolume;
  late bool _vibrate;
  late bool _allowSnooze;
  late int _snoozeMinutes;
  late List<MissionConfig> _missions;

  AlarmSound? _previewingSound;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final pos = context.read<AlarmController>().currentPosition;

    _labelController.text = existing?.label ?? '';
    _alarmType = existing?.alarmType ?? AlarmType.location;
    _latitude = existing?.latitude ?? pos?.latitude ?? 37.7749;
    _longitude = existing?.longitude ?? pos?.longitude ?? -122.4194;
    _radiusMeters = existing?.radiusMeters ?? 300;
    _locationName = existing?.locationName ?? '';
    _timeOfDay = TimeOfDay(
      hour: existing?.hour ?? 7,
      minute: existing?.minute ?? 0,
    );
    _triggerMode = TriggerMode.onEnterRecurring;
    final initialDays = existing?.activeDays ?? const <int>[];
    _activeDays =
        initialDays.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : [...initialDays];
    _sound = existing?.sound ?? AlarmSound.classic;
    _customSoundPath = existing?.customSoundPath;
    _customSoundName = existing?.customSoundName;
    _volume = existing?.volume ?? 1.0;
    _gradualVolume = existing?.gradualVolume ?? true;
    _vibrate = existing?.vibrate ?? true;
    _allowSnooze = existing?.allowSnooze ?? true;
    _snoozeMinutes = existing?.snoozeMinutes ?? 5;
    _missions = [...(existing?.missions ?? const <MissionConfig>[])];
  }

  @override
  void dispose() {
    _labelController.dispose();
    _previewAudio.dispose();
    super.dispose();
  }

  Future<void> _openMapPicker(AppLocalizations l10n) async {
    final result = await Navigator.of(context).push<PickedLocation>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLatitude: _latitude,
          initialLongitude: _longitude,
          initialRadiusMeters: _radiusMeters,
          initialLocationName: _locationName,
        ),
      ),
    );
    if (result != null) {
      setState(() {
        _latitude = result.latitude;
        _longitude = result.longitude;
        _radiusMeters = result.radiusMeters;
        _locationName = result.locationName;
        if (_labelController.text.trim().isEmpty &&
            result.locationName.isNotEmpty) {
          _labelController.text = result.locationName.split(',').first.trim();
        }
      });
    }
  }

  Future<void> _addOrEditMission({MissionConfig? existing, int? index}) async {
    final result = await showModalBottomSheet<MissionConfig>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => MissionConfigSheet(initial: existing),
    );
    if (result != null) {
      setState(() {
        if (index != null) {
          _missions[index] = result;
        } else {
          _missions.add(result);
        }
      });
    }
  }

  Future<void> _pickCustomRingtone(AppLocalizations l10n) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac'],
      );
      if (result == null || result.files.isEmpty) return;

      final picked = result.files.first;
      final sourcePath = picked.path;
      if (sourcePath == null) return;

      final docsDir = await getApplicationDocumentsDirectory();
      final ringtoneDir = Directory('${docsDir.path}/ringtones');
      if (!ringtoneDir.existsSync()) {
        ringtoneDir.createSync(recursive: true);
      }
      final ext = picked.extension ?? 'mp3';
      final destPath = '${ringtoneDir.path}/${const Uuid().v4()}.$ext';
      await File(sourcePath).copy(destPath);

      if (!mounted) return;
      setState(() {
        _customSoundPath = destPath;
        _customSoundName = picked.name;
        _sound = AlarmSound.custom;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.t('ringtone_saved')}: ${picked.name}')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('ringtone_error'))),
        );
      }
    }
  }

  Future<void> _togglePreviewSound(AlarmSound sound) async {
    if (_previewingSound == sound) {
      await _previewAudio.stopAlarm();
      setState(() => _previewingSound = null);
    } else {
      setState(() => _previewingSound = sound);
      await _previewAudio.previewSound(
        sound,
        customPath: _customSoundPath,
        volume: _volume,
      );
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOfDay,
    );
    if (picked != null) {
      setState(() => _timeOfDay = picked);
    }
  }

  Future<void> _save(AppLocalizations l10n) async {
    if (_activeDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.t('choose_day_error'))),
      );
      return;
    }
    await _previewAudio.stopAlarm();
    final defaultLabel = _alarmType == AlarmType.time
        ? l10n.t('new_time_alarm')
        : l10n.t('new_location_alarm');
    final label = _labelController.text.trim().isEmpty
        ? defaultLabel
        : _labelController.text.trim();

    final resolvedLocationName = _alarmType == AlarmType.time
        ? ''
        : (_locationName.isNotEmpty
            ? _locationName
            : '${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)}');

    final alarm = LocationAlarm(
      id: widget.existing?.id ?? const Uuid().v4(),
      alarmType: _alarmType,
      label: label,
      locationName: resolvedLocationName,
      latitude: _latitude,
      longitude: _longitude,
      radiusMeters: _radiusMeters,
      hour: _timeOfDay.hour,
      minute: _timeOfDay.minute,
      isEnabled: widget.existing?.isEnabled ?? true,
      triggerMode: _triggerMode,
      activeDays: _activeDays,
      sound: _sound,
      customSoundPath: _customSoundPath,
      customSoundName: _customSoundName,
      volume: _volume,
      gradualVolume: _gradualVolume,
      vibrate: _vibrate,
      allowSnooze: _allowSnooze,
      snoozeMinutes: _snoozeMinutes,
      missions: _missions,
    );

    if (!mounted) return;
    final controller = context.read<AlarmController>();
    if (widget.existing != null) {
      await controller.updateAlarm(alarm);
    } else {
      await controller.addAlarm(alarm);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    if (widget.existing == null) return;
    await _previewAudio.stopAlarm();
    if (!mounted) return;
    await context.read<AlarmController>().deleteAlarm(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  String _timeUntilRingText(AppLocalizations l10n) {
    final now = DateTime.now();
    final preview = LocationAlarm(
      id: 'preview',
      alarmType: AlarmType.time,
      label: '',
      hour: _timeOfDay.hour,
      minute: _timeOfDay.minute,
      activeDays: _activeDays,
      isEnabled: true,
    );
    final next = preview.nextTimeTrigger(now);
    if (next == null) return '';

    final diff = next.difference(now);
    final totalMins = diff.inMinutes < 1 ? 1 : diff.inMinutes;
    final days = totalMins ~/ (60 * 24);
    final hours = (totalMins % (60 * 24)) ~/ 60;
    final mins = totalMins % 60;

    final dayTag = next.day == now.day && next.month == now.month
        ? l10n.t('today')
        : (next.difference(DateTime(now.year, now.month, now.day)).inDays == 1
            ? l10n.t('tomorrow')
            : l10n.weekdayName(next.weekday));

    final span = days > 0
        ? '${days}d ${hours}h ${mins}m'
        : (hours > 0 ? '${hours}h ${mins}m' : '${mins}m');
    return '${l10n.t('rings_in')} $span ($dayTag)';
  }

  String? _locationEtaText(AlarmController controller, AppLocalizations l10n) {
    final pos = controller.currentPosition;
    if (pos == null) return null;
    final preview = LocationAlarm(
      id: 'preview',
      label: '',
      latitude: _latitude,
      longitude: _longitude,
      radiusMeters: _radiusMeters,
    );
    final dist = preview.distanceFrom(pos.latitude, pos.longitude);
    if (dist <= _radiusMeters) {
      return '${l10n.t('inside_zone')} (${dist.round()} m)';
    }
    final remaining = dist - _radiusMeters;
    final distStr = dist >= 1000
        ? '${(dist / 1000).toStringAsFixed(1)} km'
        : '${dist.round()} m';
    final driveMins = (remaining / 666.0).ceil(); // ~40 km/h urban avg
    final walkMins = (remaining / 80.0).ceil(); // ~4.8 km/h walking
    return '$distStr ${l10n.t('away')} · ~${driveMins}m 🚗 / ~${walkMins}m 🚶';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEditing = widget.existing != null;
    final controller = context.read<AlarmController>();
    final displayLocation = _locationName.isNotEmpty
        ? _locationName
        : (controller.currentPosition != null
            ? l10n.t('near_current_loc')
            : l10n.t('tap_pick_map'));

    final builtInSounds = AlarmSound.values
        .where((s) => s != AlarmSound.custom)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? l10n.t('edit_alarm')
              : (_alarmType == AlarmType.time
                  ? l10n.t('new_time_alarm')
                  : l10n.t('new_location_alarm')),
        ),
        actions: [
          if (isEditing)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded,
                  color: Colors.redAccent),
              tooltip: l10n.t('delete_alarm'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          _SectionCard(
            title: l10n.t('alarm_type'),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<AlarmType>(
                segments: [
                  ButtonSegment(
                    value: AlarmType.location,
                    icon: const Icon(Icons.location_on_rounded, size: 18),
                    label: Text(l10n.t('by_location')),
                  ),
                  ButtonSegment(
                    value: AlarmType.time,
                    icon: const Icon(Icons.alarm_rounded, size: 18),
                    label: Text(l10n.t('by_time')),
                  ),
                ],
                selected: {_alarmType},
                onSelectionChanged: (s) {
                  setState(() => _alarmType = s.first);
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _labelController,
            decoration: InputDecoration(
              labelText: l10n.t('alarm_name'),
              hintText: l10n.t('alarm_name_hint'),
              prefixIcon: const Icon(Icons.label_outline_rounded),
            ),
          ),
          const SizedBox(height: 16),
          if (_alarmType == AlarmType.location)
            _SectionCard(
              title: l10n.t('target_location'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          const Icon(Icons.map_rounded, color: AppTheme.accent),
                    ),
                    title: Text(
                      displayLocation,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${l10n.t('trigger_within')} ${_radiusMeters >= 1000 ? '${(_radiusMeters / 1000).toStringAsFixed(1)} km' : '${_radiusMeters.round()} m'} · '
                      '${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondaryOf(context),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openMapPicker(l10n),
                  ),
                  if (_locationEtaText(controller, l10n) != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.radarGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.near_me_rounded,
                              size: 16, color: AppTheme.radarGreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _locationEtaText(controller, l10n)!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.radarGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            _SectionCard(
              title: l10n.t('target_time'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.alarm_rounded,
                          color: AppTheme.accent),
                    ),
                    title: Text(
                      _timeOfDay.format(context),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.accent,
                      ),
                    ),
                    subtitle: Text(
                      l10n.t('pick_time'),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondaryOf(context),
                      ),
                    ),
                    trailing: const Icon(Icons.edit_rounded),
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.hourglass_bottom_rounded,
                            size: 16, color: AppTheme.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _timeUntilRingText(l10n),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          _SectionCard(
            title: l10n.t('dismissal_tasks'),
            trailing: TextButton.icon(
              onPressed: () => _addOrEditMission(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.t('add_task')),
            ),
            child: _missions.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.t('no_tasks_hint'),
                      style: TextStyle(
                        color: AppTheme.textSecondaryOf(context),
                        fontSize: 13,
                      ),
                    ),
                  )
                : Column(
                    children: List.generate(_missions.length, (index) {
                      final mission = _missions[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.elevatedOf(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.borderOf(context)),
                        ),
                        child: ListTile(
                          leading: Icon(mission.icon, color: AppTheme.accent),
                          title: Text(
                            mission.localizedTitle(l10n),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            mission.localizedSummary(l10n),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondaryOf(context),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.tune_rounded, size: 20),
                                onPressed: () => _addOrEditMission(
                                  existing: mission,
                                  index: index,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded,
                                    size: 20, color: Colors.redAccent),
                                onPressed: () {
                                  setState(() => _missions.removeAt(index));
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: l10n.t('schedule_behavior'),
            trailing: TextButton.icon(
              onPressed: () {
                setState(() {
                  if (_activeDays.length == 7) {
                    _activeDays = [DateTime.now().weekday];
                  } else {
                    _activeDays = [1, 2, 3, 4, 5, 6, 7];
                  }
                });
              },
              icon: Icon(
                _activeDays.length == 7
                    ? Icons.check_circle_rounded
                    : Icons.select_all_rounded,
                size: 18,
                color: _activeDays.length == 7
                    ? AppTheme.radarGreen
                    : AppTheme.accent,
              ),
              label: Text(
                l10n.t('every_day'),
                style: TextStyle(
                  color: _activeDays.length == 7
                      ? AppTheme.radarGreen
                      : AppTheme.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _activeDays.isEmpty
                      ? l10n.t('choose_day_error')
                      : l10n.t('active_days_hint'),
                  style: TextStyle(
                    fontSize: 12,
                    color: _activeDays.isEmpty
                        ? Colors.redAccent
                        : AppTheme.textSecondaryOf(context),
                    fontWeight:
                        _activeDays.isEmpty ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (idx) {
                    final dayNum = idx + 1;
                    final selected = _activeDays.contains(dayNum);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _activeDays.remove(dayNum);
                          } else {
                            _activeDays.add(dayNum);
                          }
                        });
                      },
                      child: CircleAvatar(
                        radius: 19,
                        backgroundColor: selected
                            ? AppTheme.accent
                            : AppTheme.elevatedOf(context),
                        child: Text(
                          l10n.weekdayShort(dayNum),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : AppTheme.textSecondaryOf(context),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: l10n.t('sound_vibration_snooze'),
            child: Column(
              children: [
                RadioGroup<AlarmSound>(
                  groupValue: _sound,
                  onChanged: (val) {
                    if (val != null) setState(() => _sound = val);
                  },
                  child: Column(
                    children: [
                      for (final sound in builtInSounds)
                        RadioListTile<AlarmSound>(
                          contentPadding: EdgeInsets.zero,
                          value: sound,
                          activeColor: AppTheme.accent,
                          title: Text(sound.localizedName(l10n)),
                          secondary: IconButton(
                            icon: Icon(
                              _previewingSound == sound
                                  ? Icons.stop_circle_rounded
                                  : Icons.play_circle_outline_rounded,
                              color: AppTheme.accent,
                            ),
                            onPressed: () => _togglePreviewSound(sound),
                          ),
                        ),
                      if (_customSoundPath != null)
                        RadioListTile<AlarmSound>(
                          contentPadding: EdgeInsets.zero,
                          value: AlarmSound.custom,
                          activeColor: AppTheme.accent,
                          title: Text(
                            _customSoundName ?? l10n.t('custom_ringtone'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            l10n.t('custom_ringtone'),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondaryOf(context),
                            ),
                          ),
                          secondary: IconButton(
                            icon: Icon(
                              _previewingSound == AlarmSound.custom
                                  ? Icons.stop_circle_rounded
                                  : Icons.play_circle_outline_rounded,
                              color: AppTheme.accent,
                            ),
                            onPressed: () =>
                                _togglePreviewSound(AlarmSound.custom),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _pickCustomRingtone(l10n),
                    icon: const Icon(Icons.upload_file_rounded),
                    label: Text(l10n.t('upload_ringtone')),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: AppTheme.borderOf(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.t('pick_audio_hint'),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 8),
                Divider(color: AppTheme.borderOf(context)),
                Row(
                  children: [
                    Icon(Icons.volume_up_rounded,
                        size: 20, color: AppTheme.textSecondaryOf(context)),
                    Expanded(
                      child: Slider(
                        value: _volume,
                        min: 0.2,
                        max: 1.0,
                        onChanged: (v) => setState(() => _volume = v),
                      ),
                    ),
                    Text('${(_volume * 100).round()}%'),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.t('gradual_volume')),
                  value: _gradualVolume,
                  onChanged: (v) => setState(() => _gradualVolume = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.t('strong_vibration')),
                  value: _vibrate,
                  onChanged: (v) => setState(() => _vibrate = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.t('allow_snooze')),
                  subtitle: _allowSnooze
                      ? Text(
                          '${l10n.t('snooze_for')} $_snoozeMinutes ${l10n.t('minutes')}',
                        )
                      : Text(l10n.t('strict_mode')),
                  value: _allowSnooze,
                  onChanged: (v) => setState(() => _allowSnooze = v),
                ),
                if (_allowSnooze)
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                          value: 3, label: Text('3 ${l10n.t('minutes')}')),
                      ButtonSegment(
                          value: 5, label: Text('5 ${l10n.t('minutes')}')),
                      ButtonSegment(
                          value: 10, label: Text('10 ${l10n.t('minutes')}')),
                    ],
                    selected: {_snoozeMinutes},
                    onSelectionChanged: (s) {
                      setState(() => _snoozeMinutes = s.first);
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _save(l10n),
              child: Text(
                isEditing ? l10n.t('save_changes') : l10n.t('create_alarm'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimaryOf(context),
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
