import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:video_wallpaper/main.dart';
import 'package:video_wallpaper/models/wallpaper_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.videowallpaper.video_wallpaper/wallpaper');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getWallpaperStatus') {
        return {
          'isActive': false,
          'videoPath': null,
          'looping': true,
          'speed': 1.0,
          'scaleMode': 'fill',
          'muted': true,
          'pauseOnBatterySaver': true,
        };
      }
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('WallpaperSettings serializes and deserializes correctly', () {
    const settings = WallpaperSettings(
      looping: false,
      speed: 1.5,
      scaleMode: WallpaperScaleMode.fit,
      muted: false,
      pauseOnBatterySaver: false,
    );

    final map = settings.toMap();
    expect(map['looping'], false);
    expect(map['speed'], 1.5);
    expect(map['scaleMode'], 'fit');
    expect(map['muted'], false);
    expect(map['pauseOnBatterySaver'], false);

    final status = WallpaperStatus.fromMap({'isActive': true, ...map});
    expect(status.isActive, true);
    expect(status.settings.scaleMode, WallpaperScaleMode.fit);
    expect(status.settings.speed, 1.5);
  });

  testWidgets('HomeScreen renders picker button and built-in presets', (tester) async {
    await tester.pumpWidget(const VideoWallpaperApp());
    await tester.pumpAndSettle();

    expect(find.text('Video Wallpaper'), findsOneWidget);
    expect(find.text('Choose Video from Device'), findsOneWidget);
    expect(find.text('Built-in Presets'), findsOneWidget);
    expect(find.text('Aurora Wave'), findsOneWidget);
    expect(find.text('Neon Pulse'), findsOneWidget);
  });
}
