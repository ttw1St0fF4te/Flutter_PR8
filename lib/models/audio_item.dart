class AudioItem {
  const AudioItem({
    required this.id,
    required this.title,
    required this.source,
    required this.sourceType,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String source;
  final String sourceType;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'source': source,
      'sourceType': sourceType,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AudioItem.fromMap(Map<String, dynamic> map) {
    return AudioItem(
      id: map['id'] as String,
      title: map['title'] as String,
      source: map['source'] as String,
      sourceType: map['sourceType'] as String,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
