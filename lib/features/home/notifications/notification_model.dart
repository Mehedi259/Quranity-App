class AppNotification {
  final String? id;
  final String title;
  final String? description;
  final String? thumbnail;
  final String? videoId;
  final String? videoUrl;
  final DateTime? createdAt;

  const AppNotification({
    this.id,
    required this.title,
    this.description,
    this.thumbnail,
    this.videoId,
    this.videoUrl,
    this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    String? readString(dynamic v) {
      final s = v?.toString();
      if (s == null) return null;
      final t = s.trim();
      return t.isEmpty ? null : t;
    }

    DateTime? readDate(dynamic v) {
      final s = readString(v);
      if (s == null) return null;
      return DateTime.tryParse(s);
    }

    // backend may return 'text' only, or {title, description}, etc.
    final title =
        readString(json['title']) ?? readString(json['text']) ?? 'New Release';

    return AppNotification(
      id: readString(json['id'] ?? json['_id']),
      title: title,
      description: readString(json['description'] ?? json['body'] ?? json['message']),
      thumbnail: readString(json['thumbnail'] ?? json['image'] ?? json['thumb']),
      videoId: readString(json['video_id'] ?? json['videoId']),
      videoUrl: readString(json['video_url'] ?? json['videoUrl'] ?? json['url']),
      createdAt: readDate(json['created_at'] ?? json['createdAt'] ?? json['date']),
    );
  }
}

