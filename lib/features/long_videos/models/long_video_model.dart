// ─── Long Video Model ──────────────────────────────────────────────────────────
// API: GET api/videos?keyword=long
// Response fields: id, title, description, video_type, video_file,
//                  thumbnail, series, trailer_video_id, trailer_video_url,
//                  uploaded_by, uploaded_at

class LongVideoModel {
  final int id;
  final String title;
  final String description;
  final String videoType;
  final String videoFile;
  final String thumbnail;
  final VideoSeries? series;
  final int? trailerVideoId;
  final String? trailerVideoUrl;
  final int uploadedBy;
  final String uploadedAt;

  const LongVideoModel({
    required this.id,
    required this.title,
    required this.description,
    required this.videoType,
    required this.videoFile,
    required this.thumbnail,
    this.series,
    this.trailerVideoId,
    this.trailerVideoUrl,
    required this.uploadedBy,
    required this.uploadedAt,
  });

  factory LongVideoModel.fromJson(Map<String, dynamic> json) {
    return LongVideoModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      videoType: (json['video_type'] ?? '').toString().toLowerCase(),
      videoFile: (json['video_file'] ?? '').toString(),
      thumbnail: (json['thumbnail'] ?? '').toString(),
      series: json['series'] != null && json['series'] is Map
          ? VideoSeries.fromJson(Map<String, dynamic>.from(json['series'] as Map))
          : null,
      trailerVideoId: (json['trailer_video_id'] as num?)?.toInt(),
      trailerVideoUrl: json['trailer_video_url']?.toString(),
      uploadedBy: (json['uploaded_by'] as num?)?.toInt() ?? 0,
      uploadedAt: (json['uploaded_at'] ?? '').toString(),
    );
  }

  /// Friendly upload time — formatted as "Apr 2026" or similar
  String get formattedDate {
    try {
      final dt = DateTime.parse(uploadedAt);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return '';
    }
  }

  /// Category label: prefer series title, fallback to videoType
  String get categoryLabel {
    if (series != null && series!.title.isNotEmpty) return series!.title;
    return switch (videoType) {
      'long'  => 'Long Video',
      'short' => 'Short Video',
      _       => 'Video',
    };
  }
}

class VideoSeries {
  final int seriesId;
  final String title;
  final int part;

  const VideoSeries({
    required this.seriesId,
    required this.title,
    required this.part,
  });

  factory VideoSeries.fromJson(Map<String, dynamic> json) {
    return VideoSeries(
      seriesId: (json['series_id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      part: (json['part'] as num?)?.toInt() ?? 1,
    );
  }
}
