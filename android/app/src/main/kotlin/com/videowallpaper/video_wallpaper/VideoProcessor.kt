package com.videowallpaper.video_wallpaper

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.Presentation
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream

object VideoProcessor {

    private const val ACTIVE_WALLPAPER_FILENAME = "active_wallpaper.mp4"

    @OptIn(UnstableApi::class)
    fun prepareAndSaveVideo(
        context: Context,
        sourcePath: String,
        startMs: Long,
        endMs: Long,
        cropToPortrait: Boolean,
        onSuccess: (String) -> Unit,
        onError: (String) -> Unit,
    ) {
        val sourceFile = File(sourcePath)
        if (!sourceFile.exists()) {
            onError("Source video file does not exist: $sourcePath")
            return
        }

        val targetFile = File(context.filesDir, ACTIVE_WALLPAPER_FILENAME)
        val needsTrim = startMs > 0L || endMs > 0L

        if (!needsTrim && !cropToPortrait) {
            Thread {
                try {
                    copyFile(sourceFile, targetFile)
                    WallpaperConfig.saveVideoPath(context, targetFile.absolutePath)
                    Handler(Looper.getMainLooper()).post {
                        onSuccess(targetFile.absolutePath)
                    }
                } catch (e: Exception) {
                    Handler(Looper.getMainLooper()).post {
                        onError(e.message ?: "Failed to copy video")
                    }
                }
            }.start()
            return
        }

        val mainHandler = Handler(Looper.getMainLooper())
        mainHandler.post {
            val tempFile = File(context.cacheDir, "temp_wallpaper_${System.currentTimeMillis()}.mp4")
            if (tempFile.exists()) tempFile.delete()

            val mediaItemBuilder = MediaItem.Builder().setUri(Uri.fromFile(sourceFile))
            if (needsTrim) {
                val clippingBuilder = MediaItem.ClippingConfiguration.Builder()
                    .setStartPositionMs(startMs.coerceAtLeast(0L))
                if (endMs > startMs) {
                    clippingBuilder.setEndPositionMs(endMs)
                }
                mediaItemBuilder.setClippingConfiguration(clippingBuilder.build())
            }

            val videoEffects = mutableListOf<Effect>()
            if (cropToPortrait) {
                videoEffects.add(
                    Presentation.createForAspectRatio(
                        9f / 16f,
                        Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP,
                    )
                )
            }

            val editedMediaItem = EditedMediaItem.Builder(mediaItemBuilder.build())
                .setEffects(Effects(emptyList(), videoEffects))
                .build()

            val transformer = Transformer.Builder(context)
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                        try {
                            if (targetFile.exists()) targetFile.delete()
                            copyFile(tempFile, targetFile)
                            tempFile.delete()
                            WallpaperConfig.saveVideoPath(context, targetFile.absolutePath)
                            onSuccess(targetFile.absolutePath)
                        } catch (e: Exception) {
                            tempFile.delete()
                            onError(e.message ?: "Failed to finalize exported video")
                        }
                    }

                    override fun onError(
                        composition: Composition,
                        exportResult: ExportResult,
                        exportException: ExportException,
                    ) {
                        tempFile.delete()
                        onError(exportException.message ?: "Video export failed")
                    }
                })
                .build()

            transformer.start(editedMediaItem, tempFile.absolutePath)
        }
    }

    private fun copyFile(src: File, dst: File) {
        FileInputStream(src).use { input ->
            FileOutputStream(dst).use { output ->
                input.copyTo(output)
            }
        }
    }
}
