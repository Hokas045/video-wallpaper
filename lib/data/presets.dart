import 'package:flutter/material.dart';

import '../models/wallpaper_settings.dart';

const List<PresetWallpaper> builtInPresets = [
  PresetWallpaper(
    id: 'aurora_wave',
    title: 'Aurora Wave',
    subtitle: 'Smooth northern lights flow',
    assetPath: 'assets/presets/aurora_wave.mp4',
    gradientColors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
  ),
  PresetWallpaper(
    id: 'neon_pulse',
    title: 'Neon Pulse',
    subtitle: 'Vibrant cyber gradient',
    assetPath: 'assets/presets/neon_pulse.mp4',
    gradientColors: [Color(0xFF3A1C71), Color(0xFFD76D77), Color(0xFFFFAF7B)],
  ),
  PresetWallpaper(
    id: 'ocean_drift',
    title: 'Ocean Drift',
    subtitle: 'Deep teal & cyan motion',
    assetPath: 'assets/presets/ocean_drift.mp4',
    gradientColors: [Color(0xFF005C97), Color(0xFF363795)],
  ),
  PresetWallpaper(
    id: 'sunset_glow',
    title: 'Sunset Glow',
    subtitle: 'Warm amber horizon',
    assetPath: 'assets/presets/sunset_glow.mp4',
    gradientColors: [Color(0xFFCB2D3E), Color(0xFFEF473A)],
  ),
];
