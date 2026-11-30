import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

enum MissionType {
  math,
  shake,
  typing,
  memory,
}

enum MathDifficulty {
  easy,
  medium,
  hard,
}

enum ShakeSensitivity {
  light,
  normal,
  hard,
}

class MissionConfig {
  final String id;
  final MissionType type;

  // Math settings
  final MathDifficulty mathDifficulty;
  final int mathCount;

  // Shake settings
  final int shakeTarget;
  final ShakeSensitivity shakeSensitivity;

  // Typing settings
  final int typingCount;
  final String customPhrase;
  final bool caseSensitive;

  // Memory tile settings
  final int memoryGridSize; // 3 (3x3) or 4 (4x4)
  final int memoryRounds;

  const MissionConfig({
    required this.id,
    required this.type,
    this.mathDifficulty = MathDifficulty.medium,
    this.mathCount = 3,
    this.shakeTarget = 25,
    this.shakeSensitivity = ShakeSensitivity.normal,
    this.typingCount = 2,
    this.customPhrase = '',
    this.caseSensitive = false,
    this.memoryGridSize = 3,
    this.memoryRounds = 2,
  });

  factory MissionConfig.defaultFor(MissionType type, {required String id}) {
    return MissionConfig(id: id, type: type);
  }

  String get title {
    switch (type) {
      case MissionType.math:
        return 'Math Problems';
      case MissionType.shake:
        return 'Shake Phone';
      case MissionType.typing:
        return 'Typing Challenge';
      case MissionType.memory:
        return 'Memory Pattern';
    }
  }

  String get summary {
    switch (type) {
      case MissionType.math:
        final diff = mathDifficulty.name[0].toUpperCase() +
            mathDifficulty.name.substring(1);
        return '$mathCount ${diff.toLowerCase()} ${mathCount == 1 ? 'problem' : 'problems'}';
      case MissionType.shake:
        return '$shakeTarget shakes (${shakeSensitivity.name})';
      case MissionType.typing:
        if (customPhrase.trim().isNotEmpty) {
          return 'Type custom phrase ($typingCount×)';
        }
        return '$typingCount ${typingCount == 1 ? 'phrase' : 'phrases'}';
      case MissionType.memory:
        return '$memoryGridSize×$memoryGridSize grid · $memoryRounds ${memoryRounds == 1 ? 'round' : 'rounds'}';
    }
  }

  String localizedTitle(AppLocalizations l10n) {
    switch (type) {
      case MissionType.math:
        return l10n.t('math_title');
      case MissionType.shake:
        return l10n.t('shake_title');
      case MissionType.typing:
        return l10n.t('typing_title');
      case MissionType.memory:
        return l10n.t('memory_title');
    }
  }

  String localizedSummary(AppLocalizations l10n) {
    switch (type) {
      case MissionType.math:
        return '$mathCount × ${l10n.t(mathDifficulty.name)}';
      case MissionType.shake:
        return '$shakeTarget × (${l10n.t(shakeSensitivity.name)})';
      case MissionType.typing:
        return '$typingCount × ${l10n.t('phrase')}';
      case MissionType.memory:
        return '$memoryGridSize×$memoryGridSize · $memoryRounds ${l10n.t('rounds')}';
    }
  }

  IconData get icon {
    switch (type) {
      case MissionType.math:
        return Icons.calculate_rounded;
      case MissionType.shake:
        return Icons.vibration_rounded;
      case MissionType.typing:
        return Icons.keyboard_alt_rounded;
      case MissionType.memory:
        return Icons.grid_view_rounded;
    }
  }

  MissionConfig copyWith({
    String? id,
    MissionType? type,
    MathDifficulty? mathDifficulty,
    int? mathCount,
    int? shakeTarget,
    ShakeSensitivity? shakeSensitivity,
    int? typingCount,
    String? customPhrase,
    bool? caseSensitive,
    int? memoryGridSize,
    int? memoryRounds,
  }) {
    return MissionConfig(
      id: id ?? this.id,
      type: type ?? this.type,
      mathDifficulty: mathDifficulty ?? this.mathDifficulty,
      mathCount: mathCount ?? this.mathCount,
      shakeTarget: shakeTarget ?? this.shakeTarget,
      shakeSensitivity: shakeSensitivity ?? this.shakeSensitivity,
      typingCount: typingCount ?? this.typingCount,
      customPhrase: customPhrase ?? this.customPhrase,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      memoryGridSize: memoryGridSize ?? this.memoryGridSize,
      memoryRounds: memoryRounds ?? this.memoryRounds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'mathDifficulty': mathDifficulty.name,
      'mathCount': mathCount,
      'shakeTarget': shakeTarget,
      'shakeSensitivity': shakeSensitivity.name,
      'typingCount': typingCount,
      'customPhrase': customPhrase,
      'caseSensitive': caseSensitive,
      'memoryGridSize': memoryGridSize,
      'memoryRounds': memoryRounds,
    };
  }

  factory MissionConfig.fromJson(Map<String, dynamic> json) {
    return MissionConfig(
      id: json['id'] as String? ?? 'mission',
      type: MissionType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MissionType.math,
      ),
      mathDifficulty: MathDifficulty.values.firstWhere(
        (e) => e.name == json['mathDifficulty'],
        orElse: () => MathDifficulty.medium,
      ),
      mathCount: (json['mathCount'] as num?)?.toInt() ?? 3,
      shakeTarget: (json['shakeTarget'] as num?)?.toInt() ?? 25,
      shakeSensitivity: ShakeSensitivity.values.firstWhere(
        (e) => e.name == json['shakeSensitivity'],
        orElse: () => ShakeSensitivity.normal,
      ),
      typingCount: (json['typingCount'] as num?)?.toInt() ?? 2,
      customPhrase: json['customPhrase'] as String? ?? '',
      caseSensitive: json['caseSensitive'] as bool? ?? false,
      memoryGridSize: (json['memoryGridSize'] as num?)?.toInt() ?? 3,
      memoryRounds: (json['memoryRounds'] as num?)?.toInt() ?? 2,
    );
  }
}
