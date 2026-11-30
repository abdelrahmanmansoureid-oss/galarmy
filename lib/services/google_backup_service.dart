import 'dart:convert';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

import '../models/app_settings.dart';
import '../models/location_alarm.dart';

class GoogleBackupPayload {
  final List<LocationAlarm> alarms;
  final AppSettings settings;

  const GoogleBackupPayload({
    required this.alarms,
    required this.settings,
  });
}

class GoogleSignInOutcome {
  final GoogleSignInAccount? account;
  final bool cancelled;
  final String? errorMessage;

  const GoogleSignInOutcome({
    this.account,
    this.cancelled = false,
    this.errorMessage,
  });

  bool get isSuccess => account != null;
}

class GoogleBackupService {
  static const String _backupFileName = 'galarmy_backup_v1.json';
  static const String androidPackageName = 'com.galarmy.galarmy';
  static const String androidDebugSha1 =
      '18:DC:35:73:7E:97:24:95:E8:F3:CF:F0:95:C9:91:FE:BB:44:EE:66';
  static const MethodChannel _configChannel =
      MethodChannel('com.galarmy.galarmy/config');

  GoogleSignIn? _googleSignIn;
  GoogleSignInAccount? _currentUser;

  GoogleSignInAccount? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  Future<bool> _hasIosGoogleConfig() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return true;
    try {
      final configured =
          await _configChannel.invokeMethod<bool>('hasGoogleSignInConfig');
      return configured ?? false;
    } catch (_) {
      return false;
    }
  }

  GoogleSignIn? _ensureClient() {
    if (_googleSignIn != null) return _googleSignIn;
    try {
      _googleSignIn = GoogleSignIn(
        scopes: [drive.DriveApi.driveAppdataScope],
      );
      return _googleSignIn;
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount?> trySilentSignIn() async {
    try {
      if (!await _hasIosGoogleConfig()) return null;
      final client = _ensureClient();
      if (client == null) return null;
      _currentUser = await client.signInSilently();
      return _currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInOutcome> signIn() async {
    if (!await _hasIosGoogleConfig()) {
      return const GoogleSignInOutcome(
        errorMessage:
            'Google Sign-In on iOS requires GIDClientID and its reversed URL scheme in Info.plist. Use Export/Restore Backup File below in the meantime.',
      );
    }

    final client = _ensureClient();
    if (client == null) {
      return const GoogleSignInOutcome(
        errorMessage:
            'Google Sign-In client could not initialize. Check iOS GIDClientID / Android OAuth configuration.',
      );
    }

    try {
      final account = await client.signIn();
      _currentUser = account;
      if (account == null) {
        return const GoogleSignInOutcome(cancelled: true);
      }
      return GoogleSignInOutcome(account: account);
    } on PlatformException catch (e) {
      final msg = '${e.code}: ${e.message ?? ''}';
      if (msg.contains('ApiException: 10') ||
          e.code == 'sign_in_failed' && msg.contains('10')) {
        return const GoogleSignInOutcome(
          errorMessage:
              'Google OAuth not configured for this APK (ApiException: 10). Register $androidPackageName + SHA-1 in Google Cloud Console, or use Export/Restore Backup File below.',
        );
      }
      if (msg.contains('ApiException: 7') || msg.contains('network_error')) {
        return const GoogleSignInOutcome(
          errorMessage: 'Network error during Google Sign-In.',
        );
      }
      return GoogleSignInOutcome(
        errorMessage: e.message ?? e.code,
      );
    } catch (e) {
      return GoogleSignInOutcome(errorMessage: e.toString());
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn?.signOut();
    } catch (_) {}
    _currentUser = null;
  }

  Future<drive.DriveApi?> _getDriveApi() async {
    final client = _ensureClient();
    if (client == null) return null;
    final authClient = await client.authenticatedClient();
    if (authClient == null) return null;
    return drive.DriveApi(authClient);
  }

  static String encodeBackupJson({
    required List<LocationAlarm> alarms,
    required AppSettings settings,
  }) {
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'updatedAt': DateTime.now().toIso8601String(),
      'alarms': alarms.map((a) => a.toJson()).toList(),
      'settings': settings.toJson(),
    });
  }

  static GoogleBackupPayload decodeBackupJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final alarms = (decoded['alarms'] as List<dynamic>? ?? const [])
        .map((e) => LocationAlarm.fromJson(e as Map<String, dynamic>))
        .toList();
    final settings = decoded['settings'] != null
        ? AppSettings.fromJson(decoded['settings'] as Map<String, dynamic>)
        : const AppSettings();
    return GoogleBackupPayload(alarms: alarms, settings: settings);
  }

  Future<void> uploadBackup({
    required List<LocationAlarm> alarms,
    required AppSettings settings,
  }) async {
    final api = await _getDriveApi();
    if (api == null) {
      throw StateError('Not signed in to Google.');
    }

    final payload = encodeBackupJson(alarms: alarms, settings: settings);
    final bytes = utf8.encode(payload);
    final media = drive.Media(Stream.value(bytes), bytes.length);

    final existingList = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName'",
      $fields: 'files(id, name)',
    );

    final existingId = existingList.files?.firstOrNull?.id;
    if (existingId != null) {
      await api.files.update(
        drive.File()..name = _backupFileName,
        existingId,
        uploadMedia: media,
      );
    } else {
      await api.files.create(
        drive.File()
          ..name = _backupFileName
          ..parents = ['appDataFolder'],
        uploadMedia: media,
      );
    }
  }

  Future<GoogleBackupPayload?> restoreBackup() async {
    final api = await _getDriveApi();
    if (api == null) {
      throw StateError('Not signed in to Google.');
    }

    final existingList = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName'",
      $fields: 'files(id, name)',
    );
    final fileId = existingList.files?.firstOrNull?.id;
    if (fileId == null) return null;

    final response = await api.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final chunks = <int>[];
    await for (final chunk in response.stream) {
      chunks.addAll(chunk);
    }

    return decodeBackupJson(utf8.decode(chunks));
  }
}
