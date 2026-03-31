import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/gallery_item.dart';

class GalleryFeedCard extends StatelessWidget {
  const GalleryFeedCard({super.key, required this.item});

  final GalleryItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              _metaLabel(),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            if (item.mediaType == MediaType.image)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _GalleryImage(source: item.source, sourceType: item.sourceType),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: VideoFeedPlayer(item: item),
              ),
          ],
        ),
      ),
    );
  }

  String _metaLabel() {
    final dateText =
        '${item.createdAt.day.toString().padLeft(2, '0')}.${item.createdAt.month.toString().padLeft(2, '0')}.${item.createdAt.year} ${item.createdAt.hour.toString().padLeft(2, '0')}:${item.createdAt.minute.toString().padLeft(2, '0')}';

    if (item.latitude != null && item.longitude != null) {
      return '$dateText • geo: ${item.latitude!.toStringAsFixed(5)}, ${item.longitude!.toStringAsFixed(5)}';
    }
    return dateText;
  }
}

class _GalleryImage extends StatefulWidget {
  const _GalleryImage({required this.source, required this.sourceType});

  final String source;
  final String sourceType;

  @override
  State<_GalleryImage> createState() => _GalleryImageState();
}

class _GalleryImageState extends State<_GalleryImage> {
  late Future<Uint8List> _localBytesFuture;

  @override
  void initState() {
    super.initState();
    _localBytesFuture = XFile(widget.source).readAsBytes();
  }

  @override
  void didUpdateWidget(covariant _GalleryImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _localBytesFuture = XFile(widget.source).readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sourceType == 'data') {
      final marker = ';base64,';
      final markerIndex = widget.source.indexOf(marker);
      if (markerIndex != -1) {
        final payload = widget.source.substring(markerIndex + marker.length);
        return Image.memory(
          base64Decode(payload),
          fit: BoxFit.cover,
          width: double.infinity,
          height: 280,
        );
      }
    }

    if (widget.source.startsWith('http') || widget.source.startsWith('data:')) {
      return Image.network(
        widget.source,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 280,
        errorBuilder: (_, __, ___) => _errorImage(),
      );
    }

    return FutureBuilder<Uint8List>(
      future: _localBytesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Container(
            color: Colors.grey.shade200,
            height: 280,
            alignment: Alignment.center,
            child: const CircularProgressIndicator(),
          );
        }

        if (!snapshot.hasData) {
          return _errorImage();
        }

        return Image.memory(
          snapshot.data!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: 280,
          errorBuilder: (_, __, ___) => _errorImage(),
        );
      },
    );
  }

  Widget _errorImage() {
    return Container(
      color: Colors.grey.shade200,
      height: 280,
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined, size: 48),
    );
  }
}

class VideoFeedPlayer extends StatefulWidget {
  const VideoFeedPlayer({super.key, required this.item});

  final GalleryItem item;

  @override
  State<VideoFeedPlayer> createState() => _VideoFeedPlayerState();
}

class _VideoFeedPlayerState extends State<VideoFeedPlayer> {
  late final VideoPlayerController _controller;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();

    final uri = widget.item.source.startsWith('http') ||
            widget.item.source.startsWith('data:')
        ? Uri.parse(widget.item.source)
        : Uri.file(widget.item.source);

    _controller = VideoPlayerController.networkUrl(uri)
      ..addListener(_onControllerTick);
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      if (!mounted) {
        return;
      }
      setState(() => _isReady = true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isReady = false);
    }
  }

  void _onControllerTick() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onControllerTick)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady || !_controller.value.isInitialized) {
      return Container(
        color: Colors.black,
        height: 260,
        alignment: Alignment.center,
        child: const Text(
          'Видео загружается...',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    final duration = _controller.value.duration;
    final position = _controller.value.position;
    final maxSeconds =
        duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
    final currentSeconds =
        position.inMilliseconds.clamp(0, duration.inMilliseconds).toDouble();

    return Container(
      color: Colors.black,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Column(
              children: [
                Slider(
                  value: currentSeconds,
                  max: maxSeconds,
                  onChanged: (value) => _controller.seekTo(
                    Duration(milliseconds: value.round()),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _seekDelta(const Duration(seconds: -10)),
                      color: Colors.white,
                      icon: const Icon(Icons.replay_10),
                    ),
                    IconButton(
                      onPressed: () {
                        if (_controller.value.isPlaying) {
                          _controller.pause();
                        } else {
                          _controller.play();
                        }
                      },
                      color: Colors.white,
                      icon: Icon(
                        _controller.value.isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_fill,
                        size: 30,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _seekDelta(const Duration(seconds: 10)),
                      color: Colors.white,
                      icon: const Icon(Icons.forward_10),
                    ),
                    const Spacer(),
                    Text(
                      '${_formatDuration(position)} / ${_formatDuration(duration)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _seekDelta(Duration delta) {
    final duration = _controller.value.duration;
    final target = _controller.value.position + delta;
    final clamped = Duration(
      milliseconds: target.inMilliseconds.clamp(0, duration.inMilliseconds),
    );
    _controller.seekTo(clamped);
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}
