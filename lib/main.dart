import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const VideoWallpaperApp());
}

class VideoWallpaperApp extends StatelessWidget {
  const VideoWallpaperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Video Wallpaper',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
