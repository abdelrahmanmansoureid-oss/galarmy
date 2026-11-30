import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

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

  late double _latitude;
  late double _longitude;
  late double _radiusMeters;
  late String _locationName;
  late TriggerMode _triggerMode;
  late List<int> _activeDays;
  late AlarmSound _sound;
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
    _latitude = existing?.latitude ?? pos?.latitude ?? 37.7749;
    _longitude = existing?.longitude ?? pos?.longitude ?? -122.4194;
    _radiusMeters = existing?.radiusMeters ?? 300;
    _locationName = existing?.locationName ??
        (pos != null ? 'Near current location' : 'Tap to pick on map');
    _triggerMode = existing?.triggerMode ?? TriggerMode.onEnterRecurring;
    _activeDays = [...(existing?.activeDays ?? const <int>[])];
    _sound = existing?.sound ?? AlarmSound.classic;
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

  Future<void> _openMapPicker() async {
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
      backgroundColor: AppTheme.surface,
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

  Future<void> _togglePreviewSound(AlarmSound sound) async {
    if (_previewingSound == sound) {
      await _previewAudio.stopAlarm();
      setState(() => _previewingSound = null);
    } else {
      setState(() => _previewingSound = sound);
      await _previewAudio.previewSound(sound, volume: _volume);
    }
  }

  Future<void> _save() async {
    await _previewAudio.stopAlarm();
    final label = _labelController.text.trim().isEmpty
        ? 'Location Alarm'
        : _labelController.text.trim();

    final alarm = LocationAlarm(
      id: widget.existing?.id ?? const Uuid().v4(),
      label: label,
      locationName: _locationName,
      latitude: _latitude,
      longitude: _longitude,
      radiusMeters: _radiusMeters,
      isEnabled: widget.existing?.isEnabled ?? true,
      triggerMode: _triggerMode,
      activeDays: _activeDays,
      sound: _sound,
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

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Location Alarm' : 'New Location Alarm'),
        actions: [
          if (isEditing)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded,
                  color: Colors.redAccent),
              tooltip: 'Delete alarm',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          TextField(
            controller: _labelController,
            decoration: const InputDecoration(
              labelText: 'Alarm Name',
              hintText: 'e.g., Central Station Stop, Gym, Office',
              prefixIcon: Icon(Icons.label_outline_rounded),
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Target Location & Radius',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.map_rounded, color: AppTheme.accent),
              ),
              title: Text(
                _locationName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Trigger within ${_radiusMeters >= 1000 ? '${(_radiusMeters / 1000).toStringAsFixed(1)} km' : '${_radiusMeters.round()} m'} · '
                '${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)}',
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _openMapPicker,
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Dismissal Tasks (Alarmy Missions)',
            trailing: TextButton.icon(
              onPressed: () => _addOrEditMission(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Task'),
            ),
            child: _missions.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No tasks added yet. Tap "Add Task" to require Math, Shake, Typing, or Memory tasks to stop this alarm.',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  )
                : Column(
                    children: List.generate(_missions.length, (index) {
                      final mission = _missions[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: ListTile(
                          leading: Icon(mission.icon, color: AppTheme.accent),
                          title: Text(
                            mission.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            mission.summary,
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary),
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
            title: 'Schedule & Trigger Behavior',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Active days (leave all unselected for every day)',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
                            : AppTheme.surfaceElevated,
                        child: Text(
                          dayLabels[idx],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                SegmentedButton<TriggerMode>(
                  segments: const [
                    ButtonSegment(
                      value: TriggerMode.onEnterRecurring,
                      label: Text('Recurring'),
                    ),
                    ButtonSegment(
                      value: TriggerMode.triggerOnce,
                      label: Text('Once only'),
                    ),
                  ],
                  selected: {_triggerMode},
                  onSelectionChanged: (s) {
                    setState(() => _triggerMode = s.first);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Sound, Vibration & Snooze',
            child: Column(
              children: [
                for (final sound in AlarmSound.values)
                  RadioListTile<AlarmSound>(
                    contentPadding: EdgeInsets.zero,
                    value: sound,
                    groupValue: _sound,
                    activeColor: AppTheme.accent,
                    title: Text(sound.displayName),
                    secondary: IconButton(
                      icon: Icon(
                        _previewingSound == sound
                            ? Icons.stop_circle_rounded
                            : Icons.play_circle_outline_rounded,
                        color: AppTheme.accent,
                      ),
                      onPressed: () => _togglePreviewSound(sound),
                    ),
                    onChanged: (val) {
                      if (val != null) setState(() => _sound = val);
                    },
                  ),
                const Divider(color: AppTheme.border),
                Row(
                  children: [
                    const Icon(Icons.volume_up_rounded,
                        size: 20, color: AppTheme.textSecondary),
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
                  title: const Text('Gradual volume fade-in'),
                  value: _gradualVolume,
                  onChanged: (v) => setState(() => _gradualVolume = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Strong vibration'),
                  value: _vibrate,
                  onChanged: (v) => setState(() => _vibrate = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow snooze'),
                  subtitle: _allowSnooze
                      ? Text('Snooze for $_snoozeMinutes minutes')
                      : const Text('Strict mode — must finish tasks'),
                  value: _allowSnooze,
                  onChanged: (v) => setState(() => _allowSnooze = v),
                ),
                if (_allowSnooze)
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 3, label: Text('3 min')),
                      ButtonSegment(value: 5, label: Text('5 min')),
                      ButtonSegment(value: 10, label: Text('10 min')),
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
              onPressed: _save,
              child: Text(
                isEditing ? 'Save Changes' : 'Create Location Alarm',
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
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
