import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../l10n/app_localizations.dart';
import '../models/mission_config.dart';
import '../theme/app_theme.dart';
import 'missions/math_mission_widget.dart';
import 'missions/memory_mission_widget.dart';
import 'missions/shake_mission_widget.dart';
import 'missions/typing_mission_widget.dart';

class MissionConfigSheet extends StatefulWidget {
  final MissionConfig? initial;

  const MissionConfigSheet({super.key, this.initial});

  @override
  State<MissionConfigSheet> createState() => _MissionConfigSheetState();
}

class _MissionConfigSheetState extends State<MissionConfigSheet> {
  late MissionConfig _config;
  late TextEditingController _phraseController;

  @override
  void initState() {
    super.initState();
    _config = widget.initial ??
        MissionConfig.defaultFor(MissionType.math, id: const Uuid().v4());
    _phraseController = TextEditingController(text: _config.customPhrase);
  }

  @override
  void dispose() {
    _phraseController.dispose();
    super.dispose();
  }

  void _openPreview(AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: AppTheme.bgOf(ctx),
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: AppTheme.borderOf(ctx)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n.t('preview')}: ${_config.localizedTitle(l10n)}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildPreviewWidget(() {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.t('preview_passed'))),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreviewWidget(VoidCallback onComplete) {
    switch (_config.type) {
      case MissionType.math:
        return MathMissionWidget(config: _config, onComplete: onComplete);
      case MissionType.shake:
        return ShakeMissionWidget(config: _config, onComplete: onComplete);
      case MissionType.typing:
        return TypingMissionWidget(config: _config, onComplete: onComplete);
      case MissionType.memory:
        return MemoryMissionWidget(config: _config, onComplete: onComplete);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderOf(context),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.t('configure_task'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MissionType.values.map((type) {
                final selected = _config.type == type;
                final temp = MissionConfig.defaultFor(type, id: _config.id);
                return ChoiceChip(
                  avatar: Icon(temp.icon, size: 17),
                  label: Text(temp.localizedTitle(l10n)),
                  selected: selected,
                  selectedColor: AppTheme.accentSoft,
                  side: BorderSide(
                    color: selected
                        ? AppTheme.accent
                        : AppTheme.borderOf(context),
                  ),
                  onSelected: (_) {
                    setState(() {
                      _config = _config.copyWith(type: type);
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            _buildTypeOptions(l10n),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openPreview(l10n),
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    label: Text(l10n.t('try_task')),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: AppTheme.borderOf(context)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(_config),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      l10n.t('save_task'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeOptions(AppLocalizations l10n) {
    switch (_config.type) {
      case MissionType.math:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.t('difficulty'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<MathDifficulty>(
              segments: [
                ButtonSegment(
                    value: MathDifficulty.easy, label: Text(l10n.t('easy'))),
                ButtonSegment(
                    value: MathDifficulty.medium,
                    label: Text(l10n.t('medium'))),
                ButtonSegment(
                    value: MathDifficulty.hard, label: Text(l10n.t('hard'))),
              ],
              selected: {_config.mathDifficulty},
              onSelectionChanged: (set) {
                setState(() {
                  _config = _config.copyWith(mathDifficulty: set.first);
                });
              },
            ),
            const SizedBox(height: 16),
            Text(
              '${l10n.t('num_problems')}: ${_config.mathCount}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Slider(
              value: _config.mathCount.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              label: '${_config.mathCount}',
              onChanged: (v) {
                setState(() => _config = _config.copyWith(mathCount: v.round()));
              },
            ),
          ],
        );

      case MissionType.shake:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.t('target_shakes')}: ${_config.shakeTarget}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Slider(
              value: _config.shakeTarget.toDouble(),
              min: 10,
              max: 100,
              divisions: 18,
              label: '${_config.shakeTarget}',
              onChanged: (v) {
                setState(
                    () => _config = _config.copyWith(shakeTarget: v.round()));
              },
            ),
            const SizedBox(height: 8),
            Text(l10n.t('shake_sensitivity'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<ShakeSensitivity>(
              segments: [
                ButtonSegment(
                    value: ShakeSensitivity.light,
                    label: Text(l10n.t('light'))),
                ButtonSegment(
                    value: ShakeSensitivity.normal,
                    label: Text(l10n.t('normal'))),
                ButtonSegment(
                    value: ShakeSensitivity.hard, label: Text(l10n.t('hard'))),
              ],
              selected: {_config.shakeSensitivity},
              onSelectionChanged: (set) {
                setState(() {
                  _config = _config.copyWith(shakeSensitivity: set.first);
                });
              },
            ),
          ],
        );

      case MissionType.typing:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.t('phrases_to_type')}: ${_config.typingCount}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Slider(
              value: _config.typingCount.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: '${_config.typingCount}',
              onChanged: (v) {
                setState(
                    () => _config = _config.copyWith(typingCount: v.round()));
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _phraseController,
              decoration: InputDecoration(
                labelText: l10n.t('custom_phrase_label'),
                hintText: l10n.t('custom_phrase_hint'),
              ),
              onChanged: (val) {
                _config = _config.copyWith(customPhrase: val);
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.t('case_sensitive')),
              value: _config.caseSensitive,
              onChanged: (v) {
                setState(() => _config = _config.copyWith(caseSensitive: v));
              },
            ),
          ],
        );

      case MissionType.memory:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.t('grid_size'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 3, label: Text('3 × 3')),
                ButtonSegment(value: 4, label: Text('4 × 4')),
              ],
              selected: {_config.memoryGridSize},
              onSelectionChanged: (set) {
                setState(() {
                  _config = _config.copyWith(memoryGridSize: set.first);
                });
              },
            ),
            const SizedBox(height: 16),
            Text(
              '${l10n.t('rounds')}: ${_config.memoryRounds}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Slider(
              value: _config.memoryRounds.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: '${_config.memoryRounds}',
              onChanged: (v) {
                setState(
                    () => _config = _config.copyWith(memoryRounds: v.round()));
              },
            ),
          ],
        );
    }
  }
}
