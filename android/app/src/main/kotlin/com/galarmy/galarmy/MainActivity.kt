package com.galarmy.galarmy

import android.content.Context
import android.database.ContentObserver
import android.media.AudioManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val volumeChannelName = "com.galarmy.galarmy/volume"

    private var audioManager: AudioManager? = null
    private var savedAlarmVolume: Int = -1
    private var savedMusicVolume: Int = -1
    private var volumeObserver: ContentObserver? = null
    private var lockActive = false
    private val mainHandler = Handler(Looper.getMainLooper())

    private val volumeEnforcerRunnable = object : Runnable {
        override fun run() {
            if (!lockActive) return
            audioManager?.let { enforceMaxIfLowered(it) }
            mainHandler.postDelayed(this, 200L)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            volumeChannelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "lockVolume" -> {
                    lockVolume()
                    result.success(null)
                }
                "unlockVolume" -> {
                    unlockVolume()
                    result.success(null)
                }
                "isVolumeLocked" -> {
                    result.success(lockActive)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (lockActive) {
            val code = event.keyCode
            if (code == KeyEvent.KEYCODE_VOLUME_DOWN ||
                code == KeyEvent.KEYCODE_VOLUME_MUTE
            ) {
                audioManager?.let { setStreamsToMax(it) }
                return true
            }
        }
        return super.dispatchKeyEvent(event)
    }

    private fun lockVolume() {
        val am = audioManager ?: return
        if (!lockActive) {
            savedAlarmVolume = am.getStreamVolume(AudioManager.STREAM_ALARM)
            savedMusicVolume = am.getStreamVolume(AudioManager.STREAM_MUSIC)
        }
        lockActive = true

        setStreamsToMax(am)
        startVolumeObserver(am)
        mainHandler.removeCallbacks(volumeEnforcerRunnable)
        mainHandler.postDelayed(volumeEnforcerRunnable, 200L)
    }

    private fun setStreamsToMax(am: AudioManager) {
        try {
            val maxAlarm = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            am.setStreamVolume(AudioManager.STREAM_ALARM, maxAlarm, 0)
        } catch (_: Exception) {
        }

        try {
            val maxMusic = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            am.setStreamVolume(AudioManager.STREAM_MUSIC, maxMusic, 0)
        } catch (_: Exception) {
        }

        try {
            if (am.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                val maxRing = am.getStreamMaxVolume(AudioManager.STREAM_RING)
                am.setStreamVolume(AudioManager.STREAM_RING, maxRing, 0)
            }
        } catch (_: SecurityException) {
        } catch (_: Exception) {
        }
    }

    private fun enforceMaxIfLowered(am: AudioManager) {
        try {
            val maxAlarm = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            if (am.getStreamVolume(AudioManager.STREAM_ALARM) < maxAlarm) {
                am.setStreamVolume(AudioManager.STREAM_ALARM, maxAlarm, 0)
            }
        } catch (_: Exception) {
        }

        try {
            val maxMusic = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            if (am.getStreamVolume(AudioManager.STREAM_MUSIC) < maxMusic) {
                am.setStreamVolume(AudioManager.STREAM_MUSIC, maxMusic, 0)
            }
        } catch (_: Exception) {
        }
    }

    private fun startVolumeObserver(am: AudioManager) {
        stopVolumeObserver()
        val obs = object : ContentObserver(mainHandler) {
            override fun onChange(selfChange: Boolean, uri: Uri?) {
                if (!lockActive) return
                enforceMaxIfLowered(am)
            }
        }
        try {
            contentResolver.registerContentObserver(
                Settings.System.CONTENT_URI,
                true,
                obs
            )
            volumeObserver = obs
        } catch (_: Exception) {
        }
    }

    private fun unlockVolume() {
        lockActive = false
        mainHandler.removeCallbacks(volumeEnforcerRunnable)
        stopVolumeObserver()

        val am = audioManager ?: return
        if (savedAlarmVolume >= 0) {
            try {
                am.setStreamVolume(AudioManager.STREAM_ALARM, savedAlarmVolume, 0)
            } catch (_: Exception) {
            }
            savedAlarmVolume = -1
        }
        if (savedMusicVolume >= 0) {
            try {
                am.setStreamVolume(AudioManager.STREAM_MUSIC, savedMusicVolume, 0)
            } catch (_: Exception) {
            }
            savedMusicVolume = -1
        }
    }

    private fun stopVolumeObserver() {
        volumeObserver?.let {
            try {
                contentResolver.unregisterContentObserver(it)
            } catch (_: Exception) {
            }
        }
        volumeObserver = null
    }

    override fun onDestroy() {
        unlockVolume()
        super.onDestroy()
    }
}
