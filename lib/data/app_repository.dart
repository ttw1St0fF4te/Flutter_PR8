import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/audio_item.dart';
import '../models/gallery_item.dart';

const galleryBoxName = 'gallery_items';
const audioBoxName = 'audio_items';

class AppRepository {
  AppRepository()
      : _galleryBox = Hive.box(galleryBoxName),
        _audioBox = Hive.box(audioBoxName);

  final Box _galleryBox;
  final Box _audioBox;
  final _uuid = const Uuid();

  ValueListenable<Box> galleryListenable() => _galleryBox.listenable();

  ValueListenable<Box> audioListenable() => _audioBox.listenable();

  List<GalleryItem> getGalleryItems() {
    return _galleryBox.values
        .map((value) => GalleryItem.fromMap(Map<String, dynamic>.from(value)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<AudioItem> getAudioItems() {
    return _audioBox.values
        .map((value) => AudioItem.fromMap(Map<String, dynamic>.from(value)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveGalleryItem({
    required String title,
    required MediaType mediaType,
    required String source,
    required String sourceType,
    double? latitude,
    double? longitude,
  }) async {
    final item = GalleryItem(
      id: _uuid.v4(),
      title: title,
      mediaType: mediaType,
      source: source,
      sourceType: sourceType,
      createdAt: DateTime.now(),
      latitude: latitude,
      longitude: longitude,
    );
    await _galleryBox.put(item.id, item.toMap());
  }

  Future<void> saveAudioItem({
    required String title,
    required String source,
    required String sourceType,
  }) async {
    final item = AudioItem(
      id: _uuid.v4(),
      title: title,
      source: source,
      sourceType: sourceType,
      createdAt: DateTime.now(),
    );
    await _audioBox.put(item.id, item.toMap());
  }

  Future<void> clearGallery() async {
    await _galleryBox.clear();
  }

  Future<void> clearAudio() async {
    await _audioBox.clear();
  }
}
