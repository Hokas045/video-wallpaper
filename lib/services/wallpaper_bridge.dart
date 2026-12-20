import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../models/wallpaper_settings.dart';

class WallpaperBridge {
  static const MethodChannel _channel =
      MethodChannel('com.videowallpaper.video_wallpaper/wallpaper');

  Future<String> prepareAndSaveVideo({
    required String sourcePath,
    int startMs = 0,
    int endMs = 0,
    bool cropToPortrait = false,
  }) async {
    final result = await _channel.invokeMethod<String>(
      'prepareAndSaveVideo',
      {
        'sourcePath': sourcePath,
        'startMs': startMs,
        'endMs': endMs,
        'cropToPortrait': cropToPortrait,
      },
    );
    if (result == null || result.isEmpty) {
      throw PlatformException(
        code: 'EMPTY_RESULT',
        message: 'Native video processor returned an empty path.',
      );
    }
    return result;
  }

  Future<void> updateWallpaperSettings(WallpaperSettings settings) async {
    await _channel.invokeMethod<bool>(
      'updateWallpaperSettings',
      settings.toMap(),
    );
  }

  Future<WallpaperStatus> getWallpaperStatus() async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getWallpaperStatus',
    );
    if (raw == null) {
      return const WallpaperStatus(
        isActive: false,
        videoPath: null,
        settings: WallpaperSettings(),
      );
    }
    return WallpaperStatus.fromMap(raw);
  }

  Future<void> openLiveWallpaperSetter() async {
    await _channel.invokeMethod<bool>('openLiveWallpaperSetter');
  }

  Future<String> materializeAssetVideo(String assetPath, String id) async {
    final tempDir = await getTemporaryDirectory();
    final outFile = File('${tempDir.path}/preset_$id.mp4');
    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    await outFile.writeAsBytes(bytes, flush: true);
    return outFile.path;
  }
}
