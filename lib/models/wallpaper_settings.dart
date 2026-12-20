import 'package:flutter/material.dart';

enum WallpaperScaleMode {
  fill('fill', 'Fill Screen'),
  fit('fit', 'Fit Inside');

  const WallpaperScaleMode(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static WallpaperScaleMode fromWire(String? value) {
    return WallpaperScaleMode.values.firstWhere(
      (mode) => mode.wireValue == value,
      orElse: () => WallpaperScaleMode.fill,
    );
  }
}

class WallpaperSettings {
  const WallpaperSettings({
    this.looping = true,
    this.speed = 1.0,
    this.scaleMode = WallpaperScaleMode.fill,
    this.muted = true,
    this.pauseOnBatterySaver = true,
    this.cropToPortrait = false,
  });

  final bool looping;
  final double speed;
  final WallpaperScaleMode scaleMode;
  final bool muted;
  final bool pauseOnBatterySaver;
  final bool cropToPortrait;

  WallpaperSettings copyWith({
    bool? looping,
    double? speed,
    WallpaperScaleMode? scaleMode,
    bool? muted,
    bool? pauseOnBatterySaver,
    bool? cropToPortrait,
  }) {
    return WallpaperSettings(
      looping: looping ?? this.looping,
      speed: speed ?? this.speed,
      scaleMode: scaleMode ?? this.scaleMode,
      muted: muted ?? this.muted,
      pauseOnBatterySaver: pauseOnBatterySaver ?? this.pauseOnBatterySaver,
      cropToPortrait: cropToPortrait ?? this.cropToPortrait,
    );
  }

  Map<String, dynamic> toMap() => {
        'looping': looping,
        'speed': speed,
        'scaleMode': scaleMode.wireValue,
        'muted': muted,
        'pauseOnBatterySaver': pauseOnBatterySaver,
      };
}

class WallpaperStatus {
  const WallpaperStatus({
    required this.isActive,
    required this.videoPath,
    required this.settings,
  });

  final bool isActive;
  final String? videoPath;
  final WallpaperSettings settings;

  factory WallpaperStatus.fromMap(Map<dynamic, dynamic> map) {
    return WallpaperStatus(
      isActive: map['isActive'] as bool? ?? false,
      videoPath: map['videoPath'] as String?,
      settings: WallpaperSettings(
        looping: map['looping'] as bool? ?? true,
        speed: (map['speed'] as num?)?.toDouble() ?? 1.0,
        scaleMode: WallpaperScaleMode.fromWire(map['scaleMode'] as String?),
        muted: map['muted'] as bool? ?? true,
        pauseOnBatterySaver: map['pauseOnBatterySaver'] as bool? ?? true,
      ),
    );
  }
}

class PresetWallpaper {
  const PresetWallpaper({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.gradientColors,
  });

  final String id;
  final String title;
  final String subtitle;
  final String assetPath;
  final List<Color> gradientColors;
}
