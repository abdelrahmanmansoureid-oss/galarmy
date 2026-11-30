import 'dart:convert';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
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

class GoogleBackupService {
  static const String _backupFileName = 'galarmy_backup_v1.json';

  GoogleSignIn? _googleSignIn;
  GoogleSignInAccount? _currentUser;

  GoogleSignInAccount? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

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
      final client = _ensureClient();
      if (client == null) return null;
      _currentUser = await client.signInSilently();
      return _currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    final client = _ensureClient();
    if (client == null) return null;
    _currentUser = await client.signIn();
    return _currentUser;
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

  Future<void> uploadBackup({
    required List<LocationAlarm> alarms,
    required AppSettings settings,
  }) async {
    final api = await _getDriveApi();
    if (api == null) {
      throw StateError('Not signed in to Google.');
    }

    final payload = jsonEncode({
      'version': 1,
      'updatedAt': DateTime.now().toIso8601String(),
      'alarms': alarms.map((a) => a.toJson()).toList(),
      'settings': settings.toJson(),
    });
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

    final decoded = jsonDecode(utf8.decode(chunks)) as Map<String, dynamic>;
    final alarms = (decoded['alarms'] as List<dynamic>? ?? const [])
        .map((e) => LocationAlarm.fromJson(e as Map<String, dynamic>))
        .toList();
    final settings = decoded['settings'] != null
        ? AppSettings.fromJson(decoded['settings'] as Map<String, dynamic>)
        : const AppSettings();

    return GoogleBackupPayload(alarms: alarms, settings: settings);
  }
}
