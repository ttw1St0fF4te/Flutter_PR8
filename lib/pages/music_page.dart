import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio/just_audio.dart';

import '../data/app_repository.dart';
import '../models/audio_item.dart';
import '../widgets/music_player_panel.dart';

class MusicPage extends StatefulWidget {
  const MusicPage({super.key, required this.repository});

  final AppRepository repository;

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  final AudioPlayer _player = AudioPlayer();

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  String? _playingId;

  @override
  void initState() {
    super.initState();

    _player.positionStream.listen((position) {
      if (mounted) {
        setState(() => _position = position);
      }
    });

    _player.durationStream.listen((duration) {
      if (mounted) {
        setState(() => _duration = duration ?? Duration.zero);
      }
    });

    _player.playerStateStream.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = state.playing);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _addAudioFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withData: true,
    );

    if (!mounted || result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    var source = file.path ?? '';
    var sourceType = 'file';

    if (source.isEmpty && file.bytes != null) {
      sourceType = 'url';
      source = _audioDataUri(file.bytes!, file.extension);
    }

    if (source.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось получить аудиофайл.')),
      );
      return;
    }

    await widget.repository.saveAudioItem(
      title: file.name,
      source: source,
      sourceType: sourceType,
    );
  }

  Future<void> _clearAudio() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Очистить музыку?'),
        content: const Text('Будут удалены все треки из списка.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );

    if (shouldClear == true) {
      await _player.stop();
      await widget.repository.clearAudio();
      if (mounted) {
        setState(() {
          _playingId = null;
          _position = Duration.zero;
          _duration = Duration.zero;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Раздел Музыка очищен.')),
        );
      }
    }
  }

  String _audioDataUri(Uint8List bytes, String? extension) {
    final normalized = (extension ?? '').toLowerCase();
    final mime = switch (normalized) {
      'wav' => 'audio/wav',
      'ogg' => 'audio/ogg',
      'aac' => 'audio/aac',
      _ => 'audio/mpeg',
    };
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  Future<void> _showAddSourceSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.audiotrack_outlined),
                title: const Text('Загрузить файл'),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await _addAudioFile();
                },
              ),
              ListTile(
                leading: const Icon(Icons.link_outlined),
                title: const Text('Добавить URL'),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await _showAddUrlDialog();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAddUrlDialog() async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Добавить аудио по URL'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Название (опц.)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: urlController,
                decoration: const InputDecoration(labelText: 'URL'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                final url = urlController.text.trim();
                final uri = Uri.tryParse(url);
                if (uri == null || !uri.hasScheme) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Введите корректный URL.')),
                  );
                  return;
                }

                await widget.repository.saveAudioItem(
                  title: titleController.text.trim().isEmpty
                      ? uri.pathSegments.isNotEmpty
                          ? uri.pathSegments.last
                          : 'URL аудио'
                      : titleController.text.trim(),
                  source: url,
                  sourceType: 'url',
                );

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );

    titleController.dispose();
    urlController.dispose();
  }

  Future<void> _play(AudioItem item) async {
    try {
      if (item.sourceType == 'file') {
        await _player.setFilePath(item.source);
      } else {
        await _player.setUrl(item.source);
      }
      await _player.play();
      if (mounted) {
        setState(() => _playingId = item.id);
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ошибка воспроизведения. Проверьте источник аудио.'),
        ),
      );
    }
  }

  Future<void> _pauseOrResume() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> _seekBy(Duration delta) async {
    final target = _position + delta;
    final upper = _duration.inMilliseconds > 0 ? _duration : Duration.zero;
    final clamped = Duration(
      milliseconds: target.inMilliseconds.clamp(0, upper.inMilliseconds),
    );
    await _player.seek(clamped);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Музыка'),
        actions: [
          IconButton(
            onPressed: _clearAudio,
            tooltip: 'Очистить музыку',
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: ValueListenableBuilder<Box>(
        valueListenable: widget.repository.audioListenable(),
        builder: (context, _, __) {
          final tracks = widget.repository.getAudioItems();

          if (tracks.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Список аудио пуст. Добавьте файл или ссылку через кнопку Добавить.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  itemCount: tracks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    final isCurrent = _playingId == track.id;
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: Icon(
                          isCurrent ? Icons.graphic_eq : Icons.music_note,
                        ),
                        title: Text(track.title),
                        subtitle: Text(
                          track.sourceType == 'url'
                              ? 'URL источник'
                              : 'Локальный файл',
                        ),
                        trailing: IconButton(
                          onPressed: () => _play(track),
                          icon: const Icon(Icons.play_arrow),
                        ),
                        onTap: () => _play(track),
                      ),
                    );
                  },
                ),
              ),
              MusicPlayerPanel(
                isPlaying: _isPlaying,
                position: _position,
                duration: _duration,
                onPlayPause: _pauseOrResume,
                onSeek: (value) =>
                    _player.seek(Duration(milliseconds: value.round())),
                onBack10: () => _seekBy(const Duration(seconds: -10)),
                onForward10: () => _seekBy(const Duration(seconds: 10)),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSourceSheet,
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
    );
  }
}
