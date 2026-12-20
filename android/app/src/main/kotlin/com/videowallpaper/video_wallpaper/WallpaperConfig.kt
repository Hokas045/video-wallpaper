package com.videowallpaper.video_wallpaper

import android.content.Context
import android.content.SharedPreferences

data class WallpaperConfig(
    val videoPath: String?,
    val looping: Boolean,
    val speed: Float,
    val scaleMode: String,
    val muted: Boolean,
    val pauseOnBatterySaver: Boolean,
) {
    companion object {
        const val PREFS_NAME = "video_wallpaper_prefs"
        const val KEY_VIDEO_PATH = "video_path"
        const val KEY_LOOPING = "looping"
        const val KEY_SPEED = "speed"
        const val KEY_SCALE_MODE = "scale_mode"
        const val KEY_MUTED = "muted"
        const val KEY_PAUSE_BATTERY_SAVER = "pause_battery_saver"

        const val SCALE_FILL = "fill"
        const val SCALE_FIT = "fit"

        fun prefs(context: Context): SharedPreferences =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        fun load(context: Context): WallpaperConfig {
            val p = prefs(context)
            return WallpaperConfig(
                videoPath = p.getString(KEY_VIDEO_PATH, null),
                looping = p.getBoolean(KEY_LOOPING, true),
                speed = p.getFloat(KEY_SPEED, 1.0f).coerceIn(0.25f, 3.0f),
                scaleMode = p.getString(KEY_SCALE_MODE, SCALE_FILL) ?: SCALE_FILL,
                muted = p.getBoolean(KEY_MUTED, true),
                pauseOnBatterySaver = p.getBoolean(KEY_PAUSE_BATTERY_SAVER, true),
            )
        }

        fun saveSettings(
            context: Context,
            looping: Boolean,
            speed: Float,
            scaleMode: String,
            muted: Boolean,
            pauseOnBatterySaver: Boolean,
        ) {
            prefs(context).edit()
                .putBoolean(KEY_LOOPING, looping)
                .putFloat(KEY_SPEED, speed.coerceIn(0.25f, 3.0f))
                .putString(KEY_SCALE_MODE, scaleMode)
                .putBoolean(KEY_MUTED, muted)
                .putBoolean(KEY_PAUSE_BATTERY_SAVER, pauseOnBatterySaver)
                .apply()
        }

        fun saveVideoPath(context: Context, path: String) {
            prefs(context).edit()
                .putString(KEY_VIDEO_PATH, path)
                .putLong("video_updated_at", System.currentTimeMillis())
                .apply()
        }
    }
}
