package com.videowallpaper.video_wallpaper

import android.app.WallpaperManager
import android.content.ComponentName
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.videowallpaper.video_wallpaper/wallpaper"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "prepareAndSaveVideo" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val startMs = (call.argument<Number>("startMs") ?: 0).toLong()
                        val endMs = (call.argument<Number>("endMs") ?: 0).toLong()
                        val cropToPortrait = call.argument<Boolean>("cropToPortrait") ?: false

                        if (sourcePath.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "sourcePath is required", null)
                            return@setMethodCallHandler
                        }

                        VideoProcessor.prepareAndSaveVideo(
                            context = applicationContext,
                            sourcePath = sourcePath,
                            startMs = startMs,
                            endMs = endMs,
                            cropToPortrait = cropToPortrait,
                            onSuccess = { savedPath -> result.success(savedPath) },
                            onError = { message -> result.error("EXPORT_ERROR", message, null) },
                        )
                    }

                    "updateWallpaperSettings" -> {
                        val looping = call.argument<Boolean>("looping") ?: true
                        val speed = (call.argument<Number>("speed") ?: 1.0).toFloat()
                        val scaleMode =
                            call.argument<String>("scaleMode") ?: WallpaperConfig.SCALE_FILL
                        val muted = call.argument<Boolean>("muted") ?: true
                        val pauseOnBatterySaver =
                            call.argument<Boolean>("pauseOnBatterySaver") ?: true

                        WallpaperConfig.saveSettings(
                            context = applicationContext,
                            looping = looping,
                            speed = speed,
                            scaleMode = scaleMode,
                            muted = muted,
                            pauseOnBatterySaver = pauseOnBatterySaver,
                        )
                        result.success(true)
                    }

                    "getWallpaperStatus" -> {
                        val config = WallpaperConfig.load(applicationContext)
                        val wallpaperManager = WallpaperManager.getInstance(applicationContext)
                        val activeComponent = wallpaperManager.wallpaperInfo?.component
                        val ourComponent = ComponentName(this, VideoWallpaperService::class.java)
                        val isActive = activeComponent == ourComponent

                        result.success(
                            mapOf(
                                "isActive" to isActive,
                                "videoPath" to config.videoPath,
                                "looping" to config.looping,
                                "speed" to config.speed.toDouble(),
                                "scaleMode" to config.scaleMode,
                                "muted" to config.muted,
                                "pauseOnBatterySaver" to config.pauseOnBatterySaver,
                            )
                        )
                    }

                    "openLiveWallpaperSetter" -> {
                        try {
                            val component = ComponentName(this, VideoWallpaperService::class.java)
                            val intent = Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).apply {
                                putExtra(
                                    WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                                    component,
                                )
                            }
                            if (intent.resolveActivity(packageManager) != null) {
                                startActivity(intent)
                            } else {
                                startActivity(Intent(WallpaperManager.ACTION_LIVE_WALLPAPER_CHOOSER))
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("WALLPAPER_INTENT_ERROR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
