import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';

import '../models/location_alarm.dart';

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
          options: const {
            AVAudioSessionOptions.mixWithOthers,
          },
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

  Future<void> startAlarm(LocationAlarm alarm) async {
    await stopAlarm();
    _isRinging = true;

    await _configureAlarmAudioContext();
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);

    final targetVolume = alarm.volume.clamp(0.1, 1.0);
    final startVolume = alarm.gradualVolume ? 0.15 : targetVolume;
    await _audioPlayer.setVolume(startVolume);
    await _audioPlayer.play(_resolveSource(alarm.sound, alarm.customSoundPath));

    // Backup loop listener in case a platform/codec fires completion even in loop mode.
    _completeSub = _audioPlayer.onPlayerComplete.listen((_) async {
      if (!_isRinging) return;
      try {
        await _audioPlayer
            .play(_resolveSource(alarm.sound, alarm.customSoundPath));
      } catch (_) {}
    });

    if (alarm.gradualVolume && targetVolume > startVolume) {
      const steps = 15;
      var currentStep = 0;
      _rampTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
        currentStep++;
        final nextVol =
            startVolume + ((targetVolume - startVolume) * (currentStep / steps));
        await _audioPlayer.setVolume(nextVol.clamp(0.1, 1.0));
        if (currentStep >= steps) {
          timer.cancel();
        }
      });
    }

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
  }

  Future<void> dispose() async {
    await stopAlarm();
    await _player?.dispose();
    _player = null;
  }
}
