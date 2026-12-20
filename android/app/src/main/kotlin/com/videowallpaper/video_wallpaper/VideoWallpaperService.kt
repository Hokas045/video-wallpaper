package com.videowallpaper.video_wallpaper

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import java.io.File

class VideoWallpaperService : WallpaperService() {

    override fun onCreateEngine(): Engine = VideoEngine()

    inner class VideoEngine : Engine(), SharedPreferences.OnSharedPreferenceChangeListener {
        private var player: ExoPlayer? = null
        private var currentConfig: WallpaperConfig = WallpaperConfig.load(applicationContext)
        private var loadedVideoPath: String? = null
        private var isSurfaceReady = false

        private val powerSaveReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action == PowerManager.ACTION_POWER_SAVE_MODE_CHANGED) {
                    updatePlaybackState()
                }
            }
        }

        override fun onCreate(surfaceHolder: SurfaceHolder?) {
            super.onCreate(surfaceHolder)
            WallpaperConfig.prefs(applicationContext)
                .registerOnSharedPreferenceChangeListener(this)

            val filter = IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                applicationContext.registerReceiver(
                    powerSaveReceiver,
                    filter,
                    Context.RECEIVER_NOT_EXPORTED,
                )
            } else {
                @Suppress("DEPRECATION")
                applicationContext.registerReceiver(powerSaveReceiver, filter)
            }
        }

        override fun onSurfaceCreated(holder: SurfaceHolder) {
            super.onSurfaceCreated(holder)
            isSurfaceReady = true
            initializePlayer(holder)
        }

        override fun onSurfaceChanged(
            holder: SurfaceHolder,
            format: Int,
            width: Int,
            height: Int,
        ) {
            super.onSurfaceChanged(holder, format, width, height)
            player?.setVideoSurface(holder.surface)
        }

        override fun onVisibilityChanged(visible: Boolean) {
            super.onVisibilityChanged(visible)
            updatePlaybackState()
        }

        override fun onSurfaceDestroyed(holder: SurfaceHolder) {
            super.onSurfaceDestroyed(holder)
            isSurfaceReady = false
            releasePlayer()
        }

        override fun onDestroy() {
            WallpaperConfig.prefs(applicationContext)
                .unregisterOnSharedPreferenceChangeListener(this)
            try {
                applicationContext.unregisterReceiver(powerSaveReceiver)
            } catch (_: IllegalArgumentException) {
                // Receiver already unregistered.
            }
            releasePlayer()
            super.onDestroy()
        }

        override fun onSharedPreferenceChanged(
            sharedPreferences: SharedPreferences?,
            key: String?,
        ) {
            currentConfig = WallpaperConfig.load(applicationContext)
            if (!isSurfaceReady) return

            val exo = player ?: run {
                initializePlayer(surfaceHolder)
                return
            }

            if (key == WallpaperConfig.KEY_VIDEO_PATH || key == "video_updated_at") {
                loadMediaItem(exo, currentConfig.videoPath)
            } else {
                applyPlayerSettings(exo, currentConfig)
            }
            updatePlaybackState()
        }

        @OptIn(UnstableApi::class)
        private fun initializePlayer(holder: SurfaceHolder) {
            releasePlayer()
            currentConfig = WallpaperConfig.load(applicationContext)

            val exo = ExoPlayer.Builder(applicationContext).build()
            exo.setVideoSurface(holder.surface)
            applyPlayerSettings(exo, currentConfig)
            loadMediaItem(exo, currentConfig.videoPath)

            player = exo
            updatePlaybackState()
        }

        @OptIn(UnstableApi::class)
        private fun applyPlayerSettings(exo: ExoPlayer, config: WallpaperConfig) {
            exo.repeatMode = if (config.looping) Player.REPEAT_MODE_ALL else Player.REPEAT_MODE_OFF
            exo.playbackParameters = PlaybackParameters(config.speed)
            exo.volume = if (config.muted) 0f else 1f
            exo.videoScalingMode = if (config.scaleMode == WallpaperConfig.SCALE_FIT) {
                C.VIDEO_SCALING_MODE_SCALE_TO_FIT
            } else {
                C.VIDEO_SCALING_MODE_SCALE_TO_FIT_WITH_CROPPING
            }
        }

        private fun loadMediaItem(exo: ExoPlayer, path: String?) {
            if (path.isNullOrBlank()) return
            val file = File(path)
            if (!file.exists()) return

            loadedVideoPath = path
            val mediaItem = MediaItem.fromUri(Uri.fromFile(file))
            exo.setMediaItem(mediaItem)
            exo.prepare()
        }

        private fun updatePlaybackState() {
            val exo = player ?: return
            val powerManager =
                applicationContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
            val batterySaverActive =
                currentConfig.pauseOnBatterySaver && (powerManager?.isPowerSaveMode == true)

            if (isVisible && isSurfaceReady && !batterySaverActive && loadedVideoPath != null) {
                exo.playWhenReady = true
                if (!exo.isPlaying && exo.playbackState == Player.STATE_ENDED && !currentConfig.looping) {
                    // Respect non-looping end state.
                } else {
                    exo.play()
                }
            } else {
                exo.playWhenReady = false
                exo.pause()
            }
        }

        private fun releasePlayer() {
            player?.let { exo ->
                exo.setVideoSurface(null)
                exo.release()
            }
            player = null
            loadedVideoPath = null
        }
    }
}
