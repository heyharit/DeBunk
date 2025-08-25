package com.themadbrogrammers.bunkmate

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.util.Log

class DndAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

        when (intent.action) {
            "com.themadbrogrammers.bunkmate.START_CLASS" -> {
                try {
                    audioManager.ringerMode = AudioManager.RINGER_MODE_VIBRATE
                    Log.d("DndAlarmReceiver", "Class started: set to vibrate.")
                } catch (e: Exception) {
                    Log.e("DndAlarmReceiver", "Error setting vibrate", e)
                }
                
                try {
                    val maxMedia = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, 0, 0)
                    Log.d("DndAlarmReceiver", "Class started: muted media volume.")
                } catch (e: Exception) {
                    Log.e("DndAlarmReceiver", "Error lowering media volume", e)
                }
            }
            "com.themadbrogrammers.bunkmate.END_CLASS" -> {
                try {
                    audioManager.ringerMode = AudioManager.RINGER_MODE_NORMAL
                    Log.d("DndAlarmReceiver", "Class ended: set to normal ringer.")
                } catch (e: Exception) {
                    Log.e("DndAlarmReceiver", "Error restoring ringer", e)
                }
                
                try {
                    val maxMedia = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, (maxMedia * 0.5).toInt(), 0)
                    Log.d("DndAlarmReceiver", "Class ended: restored media volume.")
                } catch (e: Exception) {
                    Log.e("DndAlarmReceiver", "Error restoring media volume", e)
                }
            }
        }
    }
}
