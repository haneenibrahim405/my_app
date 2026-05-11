class VideoItem {
  final String id;
  final String path;
  final String name;
  final DateTime createdAt;
  final VideoSource source;
  final String? thumbnailPath;

  VideoItem({
    required this.id,
    required this.path,
    required this.name,
    required this.createdAt,
    required this.source,
    this.thumbnailPath,
  });
VideoItem copyWith({
  String? id,
  String? path,
  String? name,
  DateTime? createdAt,
  VideoSource? source,
  String? thumbnailPath,
}) {
  return VideoItem(
    id: id ?? this.id,
    path: path ?? this.path,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    source: source ?? this.source,
    thumbnailPath: thumbnailPath ?? this.thumbnailPath,
  );
}
  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'source': source.name,
        'thumbnailPath': thumbnailPath,
      };

  factory VideoItem.fromJson(Map<String, dynamic> json) => VideoItem(
        id: json['id'] as String,
        path: json['path'] as String,
        name: json['name'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        source: VideoSource.values.firstWhere(
          (e) => e.name == json['source'],
          orElse: () => VideoSource.uploaded,
        ),
        thumbnailPath: json['thumbnailPath'] as String?,
      );

  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}

enum VideoSource { uploaded, recorded }