package com.themadbrogrammers.bunkmate

import android.content.Context
import android.media.AudioManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build

class MainActivity : FlutterActivity() {

  private val AUDIO_CHANNEL = "com.themadbrogrammers.bunkmate/audio"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    GoogleMobileAdsPlugin.registerNativeAdFactory(
      flutterEngine,
      "listTile",
      ListTileNativeAdFactory(layoutInflater)
    )

    // ─── Audio Method Channel ─────────────────────────────────────────────────
    // Provides vibrate mode + media volume control
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL)
      .setMethodCallHandler { call, result ->
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
        
        when (call.method) {
          "syncScheduleAlarms" -> {
            try {
              val alarms = call.argument<List<Map<String, Any>>>("alarms") ?: emptyList()
              val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
              val intentStart = Intent(this, DndAlarmReceiver::class.java).apply { action = "com.themadbrogrammers.bunkmate.START_CLASS" }
              val intentEnd = Intent(this, DndAlarmReceiver::class.java).apply { action = "com.themadbrogrammers.bunkmate.END_CLASS" }
              
              // Cancel previous alarms
              for (i in 0..100) {
                val pendingStart = PendingIntent.getBroadcast(this, 30000 + i, intentStart, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
                if (pendingStart != null) alarmManager.cancel(pendingStart)
                val pendingEnd = PendingIntent.getBroadcast(this, 40000 + i, intentEnd, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
                if (pendingEnd != null) alarmManager.cancel(pendingEnd)
              }
              
              alarms.forEach { alarmData ->
                val startId = alarmData["startId"] as Int
                val endId = alarmData["endId"] as Int
                val startMillis = alarmData["startMillis"] as Long
                val endMillis = alarmData["endMillis"] as Long
                
                val pStart = PendingIntent.getBroadcast(this, startId, intentStart, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                val pEnd = PendingIntent.getBroadcast(this, endId, intentEnd, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startMillis, pStart)
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, endMillis, pEnd)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, startMillis, pStart)
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, endMillis, pEnd)
                }
              }
              result.success(true)
            } catch (e: Exception) {
              result.error("ALARM_ERROR", e.message, null)
            }
          }
          "enableClassMode" -> {
            try {
              try {
                audioManager.ringerMode = AudioManager.RINGER_MODE_VIBRATE
              } catch (e: Exception) {}
              
              val maxMedia = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
              audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, 0, 0)
              result.success(true)
            } catch (e: Exception) {
              result.error("AUDIO_ERROR", e.message, null)
            }
          }
          "disableClassMode" -> {
            try {
              try {
                audioManager.ringerMode = AudioManager.RINGER_MODE_NORMAL
              } catch (e: Exception) {}
              
              val maxMedia = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
              audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, (maxMedia * 0.5).toInt(), 0)
              result.success(true)
            } catch (e: Exception) {
              result.error("AUDIO_ERROR", e.message, null)
            }
          }
          else -> result.notImplemented()
        }
      }
  }

  override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
    GoogleMobileAdsPlugin.unregisterNativeAdFactory(
      flutterEngine,
      "listTile"
    )
  }
}
