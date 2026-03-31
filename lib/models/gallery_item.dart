enum MediaType { image, video }

class GalleryItem {
  const GalleryItem({
    required this.id,
    required this.title,
    required this.mediaType,
    required this.source,
    required this.sourceType,
    required this.createdAt,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final MediaType mediaType;
  final String source;
  final String sourceType;
  final DateTime createdAt;
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'mediaType': mediaType.name,
      'source': source,
      'sourceType': sourceType,
      'createdAt': createdAt.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory GalleryItem.fromMap(Map<String, dynamic> map) {
    return GalleryItem(
      id: map['id'] as String,
      title: map['title'] as String,
      mediaType: (map['mediaType'] as String) == MediaType.video.name
          ? MediaType.video
          : MediaType.image,
      source: map['source'] as String,
      sourceType: map['sourceType'] as String,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}
