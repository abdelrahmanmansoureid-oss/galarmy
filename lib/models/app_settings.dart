import 'package:flutter/material.dart';

class AppSettings {
  final ThemeMode themeMode;
  final String languageCode;
  final bool autoSyncGoogle;
  final DateTime? lastSyncedAt;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'en',
    this.autoSyncGoogle = true,
    this.lastSyncedAt,
  });

  Locale get locale => Locale(languageCode);

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    bool? autoSyncGoogle,
    DateTime? lastSyncedAt,
    bool clearLastSynced = false,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      autoSyncGoogle: autoSyncGoogle ?? this.autoSyncGoogle,
      lastSyncedAt:
          clearLastSynced ? null : (lastSyncedAt ?? this.lastSyncedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.name,
      'languageCode': languageCode,
      'autoSyncGoogle': autoSyncGoogle,
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      languageCode: json['languageCode'] as String? ?? 'en',
      autoSyncGoogle: json['autoSyncGoogle'] as bool? ?? true,
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'] as String)
          : null,
    );
  }
}
