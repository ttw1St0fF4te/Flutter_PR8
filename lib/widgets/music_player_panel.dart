import 'package:flutter/material.dart';

class MusicPlayerPanel extends StatelessWidget {
  const MusicPlayerPanel({
    super.key,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.onPlayPause,
    required this.onSeek,
    required this.onBack10,
    required this.onForward10,
  });

  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final Future<void> Function() onPlayPause;
  final Future<void> Function(double value) onSeek;
  final Future<void> Function() onBack10;
  final Future<void> Function() onForward10;

  @override
  Widget build(BuildContext context) {
    final maxMs = duration.inMilliseconds > 0 ? duration.inMilliseconds : 1;
    final posMs = position.inMilliseconds.clamp(0, maxMs);

    return SafeArea(
      top: false,
      child: Card(
        margin: const EdgeInsets.all(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Slider(
                value: posMs.toDouble(),
                max: maxMs.toDouble(),
                onChanged: (value) => onSeek(value),
              ),
              Row(
                children: [
                  Text(_format(position)),
                  const Spacer(),
                  Text(_format(duration)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: onBack10,
                    icon: const Icon(Icons.replay_10),
                  ),
                  IconButton.filled(
                    onPressed: onPlayPause,
                    icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                  ),
                  IconButton(
                    onPressed: onForward10,
                    icon: const Icon(Icons.forward_10),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _format(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = value.inHours;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}
