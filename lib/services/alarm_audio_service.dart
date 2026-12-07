import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

import '../models/location_alarm.dart';

/// MethodChannel used to lock/unlock device volume on Android.
/// On iOS this is a no-op (Apple does not allow apps to set system volume
/// programmatically since iOS 7) – the audio player is kept at max internal
/// gain (1.0) and the ring screen shows a warning banner instead.
const _volumeChannel = MethodChannel('com.galarmy.galarmy/volume');

class AlarmAudioService {
  AudioPlayer? _player;
  StreamSubscription<void>? _completeSub;
  Timer? _rampTimer;
  Timer? _vibrationTimer;
  bool _isRinging = false;

  AudioPlayer get _audioPlayer => _player ??= AudioPlayer();

  bool get isRinging => _isRinging;

  Future<void> _configureAlarmAudioContext() async {
    await _audioPlayer.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: true,
          stayAwake: true,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.alarm,
          audioFocus: AndroidAudioFocus.gainTransientMayDuck,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {},
        ),
      ),
    );
  }

  Source _resolveSource(AlarmSound sound, String? customPath) {
    if (sound == AlarmSound.custom &&
        customPath != null &&
        customPath.isNotEmpty &&
        File(customPath).existsSync()) {
      return DeviceFileSource(customPath);
    }
    return AssetSource(sound.assetPath);
  }

  /// Lock device volume to maximum so the user cannot silence the alarm.
  /// Android: delegates to MainActivity via MethodChannel.
  /// iOS: Apple does not allow programmatic volume changes – we just ensure
  ///       the audio player itself is at full gain.
  Future<void> lockDeviceVolume() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _volumeChannel.invokeMethod<void>('lockVolume');
      } catch (_) {}
    }
  }

  /// Restore volume to whatever it was before the alarm started.
  Future<void> unlockDeviceVolume() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _volumeChannel.invokeMethod<void>('unlockVolume');
      } catch (_) {}
    }
  }

  Future<void> startAlarm(LocationAlarm alarm) async {
    await stopAlarm();
    _isRinging = true;

    // Lock device volume BEFORE starting audio so user cannot lower it.
    await lockDeviceVolume();

    await _configureAlarmAudioContext();
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);

    // Always start at full 1.0 volume and enforce max device volume.
    await _audioPlayer.setVolume(1.0);
    await _audioPlayer.play(_resolveSource(alarm.sound, alarm.customSoundPath));

    // Backup loop listener in case a platform/codec fires completion even in loop mode.
    _completeSub = _audioPlayer.onPlayerComplete.listen((_) async {
      if (!_isRinging) return;
      try {
        await _audioPlayer.setVolume(1.0);
        await _audioPlayer
            .play(_resolveSource(alarm.sound, alarm.customSoundPath));
      } catch (_) {}
    });

    // Keep player volume at 1.0 and re-assert device volume lock while ringing.
    _rampTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!_isRinging) return;
      await lockDeviceVolume();
      try {
        await _audioPlayer.setVolume(1.0);
      } catch (_) {}
    });

    if (alarm.vibrate) {
      await _startVibrationLoop();
    }
  }

  Future<void> _startVibrationLoop() async {
    final hasVibrator = await Vibration.hasVibrator();
    if (!hasVibrator) return;

    Future<void> pulse() async {
      if (!_isRinging) return;
      final hasCustom = await Vibration.hasCustomVibrationsSupport();
      if (hasCustom) {
        await Vibration.vibrate(
          pattern: [0, 700, 300, 700, 300],
          intensities: [0, 255, 0, 255, 0],
        );
      } else {
        await Vibration.vibrate(duration: 700);
      }
    }

    await pulse();
    _vibrationTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      pulse();
    });
  }

  Future<void> previewSound(
    AlarmSound sound, {
    String? customPath,
    double volume = 0.8,
  }) async {
    await stopAlarm();
    await _configureAlarmAudioContext();
    await _audioPlayer.setReleaseMode(ReleaseMode.stop);
    await _audioPlayer.setVolume(volume.clamp(0.1, 1.0));
    await _audioPlayer.play(_resolveSource(sound, customPath));
  }

  Future<void> stopAlarm() async {
    _isRinging = false;
    await _completeSub?.cancel();
    _completeSub = null;
    _rampTimer?.cancel();
    _rampTimer = null;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    try {
      await _player?.stop();
    } catch (_) {}
    try {
      await Vibration.cancel();
    } catch (_) {}
    // Restore device volume after alarm is dismissed / snoozed.
    await unlockDeviceVolume();
  }

  Future<void> dispose() async {
    await stopAlarm();
    await _player?.dispose();
    _player = null;
  }
}
