package com.premium.todo

import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "com.premium.todo/ringtone"
    private var currentPlayer: MediaPlayer? = null
    private var audioFocusRequest: AudioFocusRequest? = null

    private val audioManager: AudioManager
        get() = getSystemService(AUDIO_SERVICE) as AudioManager

    private fun requestAudioFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                .build()
            audioFocusRequest = req
            audioManager.requestAudioFocus(req)
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                null, AudioManager.STREAM_ALARM, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
            )
        }
    }

    private fun abandonAudioFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioFocusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(null)
        }
        audioFocusRequest = null
    }

    private fun releasePlayer() {
        try { currentPlayer?.stop() } catch (_: Exception) {}
        try { currentPlayer?.release() } catch (_: Exception) {}
        currentPlayer = null
        abandonAudioFocus()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    // Returns List<Map<title, uri>> for all ringtones of the given type.
                    "getRingtones" -> {
                        val type = call.argument<Int>("type") ?: RingtoneManager.TYPE_RINGTONE
                        try {
                            val manager = RingtoneManager(this)
                            manager.setType(type)
                            val cursor = manager.cursor
                            val list = mutableListOf<Map<String, String>>()
                            while (cursor.moveToNext()) {
                                val title =
                                    cursor.getString(RingtoneManager.TITLE_COLUMN_INDEX)
                                val uri =
                                    manager.getRingtoneUri(cursor.position).toString()
                                list.add(mapOf("title" to title, "uri" to uri))
                            }
                            cursor.close()
                            result.success(list)
                        } catch (e: Exception) {
                            result.error("RINGTONE_ERROR", e.message, null)
                        }
                    }

                    // Plays a ringtone via MediaPlayer with USAGE_ALARM audio attributes.
                    // Does NOT stop on onPause — Dart code manages the lifecycle.
                    "play" -> {
                        val uri = call.argument<String>("uri")
                        val looping = call.argument<Boolean>("looping") ?: false
                        if (uri == null) {
                            result.error("PLAY_ERROR", "uri is null", null)
                            return@setMethodCallHandler
                        }
                        releasePlayer()
                        requestAudioFocus()
                        try {
                            val mp = MediaPlayer()
                            mp.setAudioAttributes(
                                AudioAttributes.Builder()
                                    .setUsage(AudioAttributes.USAGE_ALARM)
                                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                                    .build()
                            )
                            mp.setDataSource(this, android.net.Uri.parse(uri))
                            mp.isLooping = looping
                            mp.setOnErrorListener { _, _, _ ->
                                releasePlayer()
                                false
                            }
                            mp.setOnPreparedListener { player -> player.start() }
                            mp.prepareAsync()
                            currentPlayer = mp
                            result.success(null)
                        } catch (e: Exception) {
                            releasePlayer()
                            result.error("PLAY_ERROR", e.message, null)
                        }
                    }

                    // Stops the currently playing ringtone.
                    "stop" -> {
                        releasePlayer()
                        result.success(null)
                    }

                    // Keeps the screen on (true) or clears the flag (false).
                    // Called by AlarmScreen to prevent screen from turning off during alarm.
                    "keepScreenOn" -> {
                        val keep = call.argument<Boolean>("keep") ?: false
                        try {
                            if (keep) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("SCREEN_ERROR", e.message, null)
                        }
                    }

                    // Android 14+ only: check if USE_FULL_SCREEN_INTENT is granted.
                    // Returns true on older OS versions (permission is auto-granted).
                    "canUseFullScreenIntent" -> {
                        val can = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                            nm.canUseFullScreenIntent()
                        } else {
                            true
                        }
                        result.success(can)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    // onPause intentionally does NOT stop audio — Dart code manages audio lifecycle.
    // This lets the alarm keep ringing even when the screen turns off.

    override fun onDestroy() {
        super.onDestroy()
        releasePlayer()
    }
}
