import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:location/location.dart';

import '../data/app_repository.dart';
import '../models/gallery_item.dart';
import '../widgets/gallery_feed_card.dart';

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key, required this.repository});

  final AppRepository repository;

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  Future<void> _addMedia(MediaType type) async {
    final isImage = type == MediaType.image;
    final extensions = isImage
        ? ['jpg', 'jpeg', 'png', 'gif', 'webp']
        : ['mp4', 'mov', 'm4v', 'webm'];

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      withData: true,
    );

    if (!mounted || result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    var sourceType = 'file';
    var source = file.path ?? '';

    if (source.isEmpty && file.bytes != null && isImage) {
      sourceType = 'data';
      source = _bytesToDataUri(file.bytes!, file.extension);
    }

    if (source.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Не удалось получить путь к файлу. На web добавляйте фото, а видео запускайте на macOS.',
          ),
        ),
      );
      return;
    }

    double? latitude;
    double? longitude;
    if (isImage) {
      final locationData = await _tryGetCurrentLocation();
      latitude = locationData?.latitude;
      longitude = locationData?.longitude;
    }

    await widget.repository.saveGalleryItem(
      title: file.name,
      mediaType: type,
      source: source,
      sourceType: sourceType,
      latitude: latitude,
      longitude: longitude,
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isImage
              ? 'Фото добавлено в ленту.'
              : 'Видео добавлено в ленту с поддержкой перемотки.',
        ),
      ),
    );
  }

  Future<void> _clearGallery() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Очистить галерею?'),
        content: const Text('Будут удалены все фото и видео из ленты.'),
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
      await widget.repository.clearGallery();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Галерея очищена.')),
        );
      }
    }
  }

  Future<LocationData?> _tryGetCurrentLocation() async {
    final location = Location();

    try {
      var serviceEnabled = await location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
      }
      if (!serviceEnabled) {
        return null;
      }

      var permissionStatus = await location.hasPermission();
      if (permissionStatus == PermissionStatus.denied) {
        permissionStatus = await location.requestPermission();
      }

      if (permissionStatus == PermissionStatus.denied ||
          permissionStatus == PermissionStatus.deniedForever) {
        return null;
      }

      return await location.getLocation();
    } catch (_) {
      return null;
    }
  }

  String _bytesToDataUri(Uint8List bytes, String? extension) {
    final normalized = (extension ?? '').toLowerCase();
    final mime = switch (normalized) {
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Галерея (лента)'),
        actions: [
          IconButton(
            onPressed: _clearGallery,
            tooltip: 'Очистить галерею',
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: ValueListenableBuilder<Box>(
        valueListenable: widget.repository.galleryListenable(),
        builder: (context, _, __) {
          final items = widget.repository.getGalleryItems();
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Лента пока пустая. Добавьте фото или видео.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
            itemBuilder: (context, index) => GalleryFeedCard(item: items[index]),
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemCount: items.length,
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await showModalBottomSheet<void>(
            context: context,
            builder: (sheetContext) {
              return SafeArea(
                child: Wrap(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.image_outlined),
                      title: const Text('Добавить фото'),
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await _addMedia(MediaType.image);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.videocam_outlined),
                      title: const Text('Добавить видео'),
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await _addMedia(MediaType.video);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
    );
  }
}
