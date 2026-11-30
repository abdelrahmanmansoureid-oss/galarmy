import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/google_backup_service.dart';
import '../state/alarm_controller.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  String? _googleStatusNote;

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

  Future<void> _handleSignIn(
      AlarmController controller, AppLocalizations l10n) async {
    setState(() => _googleStatusNote = null);
    final outcome = await controller.signInWithGoogle();
    if (!mounted) return;
    if (!outcome.isSuccess && !outcome.cancelled) {
      final msg = outcome.errorMessage ?? l10n.t('google_signin_failed');
      setState(() => _googleStatusNote = msg);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.t('google_backup')),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _handleBackup(
      AlarmController controller, AppLocalizations l10n) async {
    final ok = await controller.backupToGoogle();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? l10n.t('backup_success') : l10n.t('google_signin_failed'),
        ),
      ),
    );
  }

  Future<void> _handleRestore(
      AlarmController controller, AppLocalizations l10n) async {
    try {
      final restored = await controller.restoreFromGoogle();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            restored
                ? l10n.t('restore_success')
                : l10n.t('no_backup_found'),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.t('google_signin_failed'))),
      );
    }
  }

  Future<void> _exportBackupFile(
      AlarmController controller, AppLocalizations l10n) async {
    try {
      final jsonStr = controller.exportBackupJson();
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: l10n.t('export_backup'),
        fileName: 'galarmy_backup.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );
      if (savedPath != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('export_success'))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('import_invalid'))),
        );
      }
    }
  }

  Future<void> _importBackupFile(
      AlarmController controller, AppLocalizations l10n) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      String raw;
      if (file.bytes != null) {
        raw = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        raw = await File(file.path!).readAsString();
      } else {
        return;
      }

      await controller.importBackupJson(raw);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('import_success'))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('import_invalid'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AlarmController>();
    final l10n = AppLocalizations.of(context);
    final user = controller.googleUser;
    final lastSynced = controller.settings.lastSyncedAt;
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('permissions_title'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    icon: Icons.my_location_rounded,
                    title: l10n.t('perm_location_bg'),
                    granted: controller.hasBackgroundPermission,
                    l10n: l10n,
                    onTap: controller.requestBackgroundLocationPermission,
                  ),
                  _PermissionRow(
                    icon: Icons.notifications_active_rounded,
                    title: l10n.t('perm_notifications'),
                    granted: controller.notificationGranted,
                    l10n: l10n,
                    onTap: controller.requestNotificationPermission,
                  ),
                  if (isAndroid) ...[
                    _PermissionRow(
                      icon: Icons.battery_saver_rounded,
                      title: l10n.t('perm_battery'),
                      granted: controller.batteryOptimizationIgnored,
                      l10n: l10n,
                      onTap: controller.requestBatteryOptimizationPermission,
                    ),
                    _PermissionRow(
                      icon: Icons.alarm_on_rounded,
                      title: l10n.t('perm_exact_alarm'),
                      granted: controller.exactAlarmGranted,
                      l10n: l10n,
                      onTap: controller.requestExactAlarmPermission,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('appearance'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.t('theme_mode'),
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: const Icon(Icons.brightness_auto_rounded,
                              size: 16),
                          label: Text(l10n.t('theme_system')),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: const Icon(Icons.light_mode_rounded, size: 16),
                          label: Text(l10n.t('theme_light')),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: const Icon(Icons.dark_mode_rounded, size: 16),
                          label: Text(l10n.t('theme_dark')),
                        ),
                      ],
                      selected: {controller.themeMode},
                      onSelectionChanged: (s) =>
                          controller.setThemeMode(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('language'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'system',
                          label: Text(l10n.t('theme_system')),
                        ),
                        ButtonSegment(
                          value: 'en',
                          label: Text(l10n.t('lang_en')),
                        ),
                        ButtonSegment(
                          value: 'ar',
                          label: Text(l10n.t('lang_ar')),
                        ),
                      ],
                      selected: {controller.languageSetting},
                      onSelectionChanged: (s) =>
                          controller.setLanguageCode(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cloud_sync_rounded,
                          color: AppTheme.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.t('google_backup'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.t('google_backup_sub'),
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (user == null) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _handleSignIn(controller, l10n),
                        icon: const Icon(Icons.login_rounded),
                        label: Text(
                          l10n.t('sign_in_google'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (_googleStatusNote != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.radarAmber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.radarAmber.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _googleStatusNote!,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                  const ClipboardData(
                                    text:
                                        'Package: ${GoogleBackupService.androidPackageName}\nSHA-1: ${GoogleBackupService.androidDebugSha1}',
                                  ),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text(l10n.t('copied_clipboard')),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: Text(l10n.t('copy_oauth_info')),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.elevatedOf(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderOf(context)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppTheme.accentSoft,
                            backgroundImage: user.photoUrl != null
                                ? NetworkImage(user.photoUrl!)
                                : null,
                            child: user.photoUrl == null
                                ? const Icon(Icons.person_rounded,
                                    color: AppTheme.accent)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayName ?? user.email,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  user.email,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondaryOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: controller.signOutGoogle,
                            child: Text(l10n.t('sign_out')),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('auto_sync')),
                      subtitle: Text(
                        lastSynced != null
                            ? '${l10n.t('last_synced')}: ${DateFormat.yMd().add_jm().format(lastSynced)}'
                            : l10n.t('not_synced'),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondaryOf(context),
                        ),
                      ),
                      value: controller.settings.autoSyncGoogle,
                      onChanged: controller.setAutoSyncGoogle,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: controller.isSyncingGoogle
                                ? null
                                : () => _handleBackup(controller, l10n),
                            icon: controller.isSyncingGoogle
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.cloud_upload_rounded),
                            label: Text(l10n.t('backup_now')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              side:
                                  BorderSide(color: AppTheme.borderOf(context)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: controller.isSyncingGoogle
                                ? null
                                : () => _handleRestore(controller, l10n),
                            icon: const Icon(Icons.cloud_download_rounded),
                            label: Text(l10n.t('restore_backup')),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Divider(color: AppTheme.borderOf(context)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: AppTheme.borderOf(context)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => _exportBackupFile(controller, l10n),
                          icon: const Icon(Icons.save_alt_rounded, size: 18),
                          label: Text(
                            l10n.t('export_backup'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: AppTheme.borderOf(context)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => _importBackupFile(controller, l10n),
                          icon: const Icon(Icons.file_open_rounded, size: 18),
                          label: Text(
                            l10n.t('import_backup'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool granted;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.granted,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = granted ? AppTheme.radarGreen : AppTheme.radarAmber;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(icon, size: 18, color: color),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      trailing: granted
          ? Chip(
              label: Text(
                l10n.t('perm_granted'),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.radarGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
              backgroundColor: AppTheme.radarGreen.withValues(alpha: 0.14),
              side: BorderSide.none,
              visualDensity: VisualDensity.compact,
            )
          : TextButton(
              onPressed: onTap,
              child: Text(l10n.t('perm_tap_enable')),
            ),
    );
  }
}
