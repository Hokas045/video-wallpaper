import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/wallpaper_settings.dart';
import '../services/wallpaper_bridge.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.videoPath,
    required this.title,
    required this.initialSettings,
    required this.bridge,
  });

  final String videoPath;
  final String title;
  final WallpaperSettings initialSettings;
  final WallpaperBridge bridge;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  static const List<double> _speedOptions = [0.5, 1.0, 1.5, 2.0];

  late VideoPlayerController _controller;
  late WallpaperSettings _settings;

  bool _initialized = false;
  bool _applying = false;
  String? _error;

  double _totalDurationMs = 1000;
  RangeValues _trimRangeMs = const RangeValues(0, 1000);

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
    _initVideo();
  }

  Future<void> _initVideo() async {
    _controller = VideoPlayerController.file(File(widget.videoPath));
    try {
      await _controller.initialize();
      final durationMs =
          _controller.value.duration.inMilliseconds.toDouble().clamp(500.0, double.infinity);

      _controller.addListener(_onVideoTick);
      await _applyControllerSettings();
      await _controller.play();

      if (mounted) {
        setState(() {
          _totalDurationMs = durationMs;
          _trimRangeMs = RangeValues(0, durationMs);
          _initialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Failed to load video: $e');
      }
    }
  }

  void _onVideoTick() {
    if (!_controller.value.isInitialized) return;
    final posMs = _controller.value.position.inMilliseconds.toDouble();
    if (posMs >= _trimRangeMs.end) {
      if (_settings.looping) {
        _controller.seekTo(Duration(milliseconds: _trimRangeMs.start.round()));
      } else {
        _controller.pause();
      }
    }
  }

  Future<void> _applyControllerSettings() async {
    if (!_controller.value.isInitialized) return;
    await _controller.setLooping(_settings.looping);
    await _controller.setPlaybackSpeed(_settings.speed);
    await _controller.setVolume(_settings.muted ? 0.0 : 1.0);
  }

  @override
  void dispose() {
    _controller.removeListener(_onVideoTick);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _applyWallpaper() async {
    if (_applying) return;
    setState(() => _applying = true);

    try {
      await widget.bridge.updateWallpaperSettings(_settings);

      final isFullClip = _trimRangeMs.start <= 50 &&
          (_totalDurationMs - _trimRangeMs.end) <= 50;

      await widget.bridge.prepareAndSaveVideo(
        sourcePath: widget.videoPath,
        startMs: isFullClip ? 0 : _trimRangeMs.start.round(),
        endMs: isFullClip ? 0 : _trimRangeMs.end.round(),
        cropToPortrait: _settings.cropToPortrait,
      );

      await widget.bridge.openLiveWallpaperSetter();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to prepare wallpaper: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }

  String _formatMs(double ms) {
    final totalSeconds = (ms / 1000).floor();
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    final tenths = ((ms % 1000) ~/ 100).toString();
    return '$minutes:$seconds.$tenths';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : !_initialized
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildPhonePreview(theme),
                            const SizedBox(height: 20),
                            _buildTrimSection(theme),
                            const SizedBox(height: 16),
                            _buildScalingSection(theme),
                            const SizedBox(height: 16),
                            _buildSpeedSection(theme),
                            const SizedBox(height: 12),
                            _buildToggleSection(),
                          ],
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: FilledButton.icon(
                          onPressed: _applying ? null : _applyWallpaper,
                          icon: _applying
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.wallpaper_rounded),
                          label: Text(
                            _applying
                                ? 'Preparing Wallpaper...'
                                : 'Set as Wallpaper',
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildPhonePreview(ThemeData theme) {
    final size = _controller.value.size;
    final boxFit = _settings.scaleMode == WallpaperScaleMode.fill
        ? BoxFit.cover
        : BoxFit.contain;

    return Center(
      child: Container(
        width: 190,
        height: 360,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: theme.colorScheme.outlineVariant,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: FittedBox(
          fit: boxFit,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: VideoPlayer(_controller),
          ),
        ),
      ),
    );
  }

  Widget _buildTrimSection(ThemeData theme) {
    final clipSeconds =
        ((_trimRangeMs.end - _trimRangeMs.start) / 1000).toStringAsFixed(1);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Trim Clip',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_formatMs(_trimRangeMs.start)} – ${_formatMs(_trimRangeMs.end)} ($clipSeconds s)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            RangeSlider(
              values: _trimRangeMs,
              min: 0,
              max: _totalDurationMs,
              onChanged: (values) {
                if (values.end - values.start < 500) return;
                setState(() => _trimRangeMs = values);
              },
              onChangeEnd: (values) {
                _controller.seekTo(Duration(milliseconds: values.start.round()));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScalingSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Scaling',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        SegmentedButton<WallpaperScaleMode>(
          segments: WallpaperScaleMode.values
              .map(
                (mode) => ButtonSegment<WallpaperScaleMode>(
                  value: mode,
                  label: Text(mode.label),
                ),
              )
              .toList(),
          selected: {_settings.scaleMode},
          onSelectionChanged: (selected) {
            setState(() {
              _settings = _settings.copyWith(scaleMode: selected.first);
            });
          },
        ),
      ],
    );
  }

  Widget _buildSpeedSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Playback Speed',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _speedOptions.map((speed) {
            final selected = (_settings.speed - speed).abs() < 0.01;
            return ChoiceChip(
              label: Text('${speed}x'),
              selected: selected,
              onSelected: (_) async {
                setState(() {
                  _settings = _settings.copyWith(speed: speed);
                });
                await _applyControllerSettings();
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildToggleSection() {
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Loop Continuously'),
          value: _settings.looping,
          onChanged: (value) async {
            setState(() => _settings = _settings.copyWith(looping: value));
            await _applyControllerSettings();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mute Audio'),
          subtitle: const Text('Recommended for wallpapers'),
          value: _settings.muted,
          onChanged: (value) async {
            setState(() => _settings = _settings.copyWith(muted: value));
            await _applyControllerSettings();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Crop to 9:16 Portrait'),
          subtitle: const Text('Re-encodes landscape clips to fit phone screen'),
          value: _settings.cropToPortrait,
          onChanged: (value) {
            setState(
              () => _settings = _settings.copyWith(cropToPortrait: value),
            );
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pause in Battery Saver'),
          subtitle: const Text('Always pauses when screen is off or hidden'),
          value: _settings.pauseOnBatterySaver,
          onChanged: (value) {
            setState(
              () => _settings = _settings.copyWith(pauseOnBatterySaver: value),
            );
          },
        ),
      ],
    );
  }
}
