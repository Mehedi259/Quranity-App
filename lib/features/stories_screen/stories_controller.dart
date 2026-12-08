import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/config/app_config.dart';
import 'package:quranity/core/network/api_constants.dart';
import 'package:quranity/core/network/dio_client.dart';
import 'package:quranity/core/localization/language_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quranity/core/services/storage_service.dart';
import '../settings/account/subscription_screen/subscription_controller.dart';
import '../ShortsScreen/shorts_subscriptions/shorts_subscriptions.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// StoriesController
// ═══════════════════════════════════════════════════════════════════════════════
class StoriesController extends GetxController {
  final _client = DioClient();

  // ── Observables ──────────────────────────────────────────────────────────────
  final RxBool isSeriesLoading = false.obs;
  final RxBool hasError        = false.obs;
  final RxString errorMessage  = ''.obs;

  final RxList<LectureSeriesModel> lectureSeries = <LectureSeriesModel>[].obs;

  // Search
  final RxString searchQuery     = ''.obs;
  final RxBool isSearchExpanded  = false.obs;

  // ── Subscription & Daily Limit ──────────────────────────────────────────────
  final RxBool isPremiumUser   = false.obs;
  final RxBool hasReachedLimit = false.obs;
  final RxInt viewedVideoCount = 0.obs;
  int get freeVideoLimit {
    if (Get.isRegistered<SubscriptionController>()) {
      return Get.find<SubscriptionController>().seriesTrailersDailyLimit;
    }
    return 3;
  }

  final Set<String> _viewedTodayVideoIds = <String>{};

  List<LectureSeriesModel> get filteredLectureSeries {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return lectureSeries;
    return lectureSeries
        .where((s) => s.title.toLowerCase().contains(q))
        .toList();
  }

  Worker? _langWorker;
  Worker? _subWorker;
  bool _isFetchingSeries = false;

  // ── Lifecycle ─────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();

    if (Get.isRegistered<SubscriptionController>()) {
      final subCtrl = Get.find<SubscriptionController>();
      isPremiumUser.value = subCtrl.hasActiveSubscription.value;
      _subWorker = ever(subCtrl.hasActiveSubscription, (bool isActive) {
        isPremiumUser.value = isActive;
        if (isActive) hasReachedLimit.value = false;
      });
    }

    _restoreDailyViewState();
    _checkAccessApiAndConsume(consume: false);
    fetchLectureSeries();

    try {
      final langCtrl = Get.find<LanguageController>();
      _langWorker = ever(langCtrl.currentLocale, (_) => fetchLectureSeries());
    } catch (_) {}
  }

  @override
  void onClose() {
    _langWorker?.dispose();
    _subWorker?.dispose();
    super.onClose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FETCH
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> fetchLectureSeries() async {
    if (_isFetchingSeries) return;
    _isFetchingSeries = true;
    isSeriesLoading.value = true;
    hasError.value = false;
    try {
      final response = await _client.get(ApiConstants.lectureSeries);
      final rawList  = _extractList(response);

      final parsed = rawList
          .map((e) => LectureSeriesModel.fromApi(e as Map<String, dynamic>))
          .toList();

      lectureSeries.assignAll(parsed);
      debugPrint('✅ [StoriesCtrl] Series loaded: ${parsed.length}');
    } catch (e) {
      debugPrint('❌ [StoriesCtrl] fetchLectureSeries error: $e');
      hasError.value    = true;
      errorMessage.value = 'failed_to_load_videos';
      // Existing data stays visible on refresh failure
    } finally {
      isSeriesLoading.value = false;
      _isFetchingSeries     = false;
    }
  }

  // ── Watch Premium ─────────────────────────────────────────────────────────
  void openMainVideo(LectureSeriesModel series) {
    if (series.mainVideo.isEmpty) return;

    if (AppConfig.kSubscriptionEnabled && !isPremiumUser.value) {
      _navigateToSubscription();
      return;
    }

    String descFor(SeriesPartModel p) {
      final d = p.video.description.trim();
      return d.isNotEmpty ? d : series.description;
    }

    final seriesVideos = <Map<String, dynamic>>[
      {
        'id': '${series.id}_main',
        'title': series.title,
        'channelName': 'app_name'.tr,
        'channelLogo': '',
        'description': series.description,
        'videoUrl': series.mainVideo,
        'thumbnailUrl': series.thumbnail,
      },
      ...series.parts.map((p) => {
            'id': p.video.id,
            'title': _partDisplayTitle(p, series),
            'channelName': 'app_name'.tr,
            'channelLogo': '',
            'description': descFor(p),
            'videoUrl': p.video.streamUrl,
            'thumbnailUrl':
                p.video.thumbnail.isNotEmpty ? p.video.thumbnail : series.thumbnail,
          }),
    ];

    Get.toNamed(AppRoutes.videoPlayer, arguments: {
      'video': {
        'id': '${series.id}_main',
        'title': series.title,
        'channelName': 'app_name'.tr,
        'channelLogo': '',
        'description': series.description,
        'videoUrl': series.mainVideo,
        'thumbnailUrl': series.thumbnail,
      },
      if (seriesVideos.isNotEmpty) 'seriesVideos': seriesVideos,
    });
  }

  // ── Watch Free Trailer ────────────────────────────────────────────────────
  Future<void> openTrailerVideo(LectureSeriesModel series) async {
    final trailerUrl = series.trailerVideo.trim();
    if (trailerUrl.isEmpty) return;

    // Check quota BEFORE navigating — paywall never interrupts active playback
    if (!AppConfig.kSubscriptionEnabled || isPremiumUser.value || _viewedTodayVideoIds.contains(series.id)) {
      _navigateToPlayer(series, trailerUrl);
      return;
    }

    if (hasReachedLimit.value) {
      _showLimitDialog();
      return;
    }

    // Show loading dialog while checking access
    Get.dialog(
      const PopScope(
        canPop: false,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGold),
          ),
        ),
      ),
      barrierDismissible: false,
    );

    final allowed = await _checkAccessApiAndConsume(consume: true);
    
    if (Get.isDialogOpen ?? false) {
      Get.back(); // Close loading dialog
    }

    if (!allowed) {
      _showLimitDialog();
    } else {
      _viewedTodayVideoIds.add(series.id);
      _persistDailyViewState();
      _navigateToPlayer(series, trailerUrl);
    }
  }

  void _navigateToPlayer(LectureSeriesModel series, String trailerUrl) {
    Get.toNamed(AppRoutes.videoPlayer, arguments: {
      'video': {
        'id': '${series.id}_trailer',
        'title': _formatTrailerTitle(series.title),
        'channelName': 'app_name'.tr,
        'channelLogo': '',
        'description': series.description,
        'videoUrl': trailerUrl,
        'thumbnailUrl': series.thumbnail,
      },
    });
  }

  // ── Watch Episode (direct tap, no selection step) ─────────────────────────
  void openVideoWithPart(LectureSeriesModel series, SeriesPartModel part) {
    if (AppConfig.kSubscriptionEnabled && !isPremiumUser.value) {
      _navigateToSubscription();
      return;
    }

    final sortedParts = series.parts.toList()
      ..sort((a, b) => a.partNumber.compareTo(b.partNumber));

    String descFor(SeriesPartModel p) {
      final d = p.video.description.trim();
      return d.isNotEmpty ? d : series.description;
    }

    Get.toNamed(AppRoutes.videoPlayer, arguments: {
      'video': {
        'id': part.video.id,
        'title': _partDisplayTitle(part, series),
        'channelName': 'app_name'.tr,
        'channelLogo': '',
        'description': descFor(part),
        'videoUrl': part.video.streamUrl,
        'thumbnailUrl':
            part.video.thumbnail.isNotEmpty ? part.video.thumbnail : series.thumbnail,
      },
      'seriesVideos': [
        if (series.mainVideo.isNotEmpty)
          {
            'id': '${series.id}_main',
            'title': series.title,
            'channelName': 'app_name'.tr,
            'channelLogo': '',
            'description': series.description,
            'videoUrl': series.mainVideo,
            'thumbnailUrl': series.thumbnail,
          },
        ...sortedParts.map((p) => {
              'id': p.video.id,
              'title': _partDisplayTitle(p, series),
              'channelName': 'app_name'.tr,
              'channelLogo': '',
              'description': descFor(p),
              'videoUrl': p.video.streamUrl,
              'thumbnailUrl':
                  p.video.thumbnail.isNotEmpty ? p.video.thumbnail : series.thumbnail,
            }),
      ],
    });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map) {
      if (response['results'] is List) return response['results'] as List;
      if (response['data'] is List) return response['data'] as List;
    }
    return [];
  }

  String _partDisplayTitle(SeriesPartModel part, LectureSeriesModel series) {
    final title = part.video.title.trim();
    return title.isNotEmpty
        ? title
        : 'part_title_format'
            .trParams({'part': part.partNumber.toString(), 'series': series.title});
  }

  String _formatTrailerTitle(String seriesTitle) =>
      'trailer_title_format'.trParams({'series': seriesTitle});

  // ═══════════════════════════════════════════════════════════════════════════
  // DAILY LIMIT LOGIC
  // ═══════════════════════════════════════════════════════════════════════════

  String _todayStamp() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-'
        '${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  Future<String> _getDailyViewedDateKey() async {
    final userId = await Get.find<StorageService>().getUserId() ?? 'anonymous';
    return 'stories_daily_viewed_date_$userId';
  }

  Future<String> _getDailyViewedIdsKey() async {
    final userId = await Get.find<StorageService>().getUserId() ?? 'anonymous';
    return 'stories_daily_viewed_ids_$userId';
  }

  Future<void> _restoreDailyViewState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _todayStamp();
      final dateKey = await _getDailyViewedDateKey();
      final idsKey = await _getDailyViewedIdsKey();
      
      final savedDate = prefs.getString(dateKey);

      _viewedTodayVideoIds.clear();
      if (savedDate == today) {
        _viewedTodayVideoIds.addAll(prefs.getStringList(idsKey) ?? const []);
      } else {
        await prefs.setString(dateKey, today);
        await prefs.remove(idsKey);
      }
    } catch (e) {
      debugPrint('❌ [Stories] Daily view state restore failed: $e');
    }
  }

  void resetLimitState() {
    _viewedTodayVideoIds.clear();
    hasReachedLimit.value = false;
    _restoreDailyViewState();
    _checkAccessApiAndConsume(consume: false);
  }

  Future<void> _persistDailyViewState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dateKey = await _getDailyViewedDateKey();
      final idsKey = await _getDailyViewedIdsKey();
      
      await prefs.setString(dateKey, _todayStamp());
      await prefs.setStringList(
        idsKey,
        _viewedTodayVideoIds.toList(growable: false),
      );
    } catch (e) {
      debugPrint('❌ [Stories] Daily view state persist failed: $e');
    }
  }

  Future<bool> _checkAccessApiAndConsume({required bool consume}) async {
    if (!AppConfig.kSubscriptionEnabled) return true;
    if (isPremiumUser.value) return true;

    try {
      final response = await _client.post(
        ApiConstants.subscriptionCheckAccess,
        body: {'feature': 'series_trailer_watch', 'consume': consume},
      );

      final allowed = response['allowed'] == true;
      viewedVideoCount.value = response['used'] ?? viewedVideoCount.value;

      if (!allowed) {
        hasReachedLimit.value = true;
      } else {
        hasReachedLimit.value = false;
      }
      return allowed;
    } catch (e) {
      debugPrint('❌ [Stories] API check-access error: $e');
    }
    return !hasReachedLimit.value;
  }







  void _showLimitDialog() {
    if (!AppConfig.kSubscriptionEnabled) return;
    if (Get.isBottomSheetOpen ?? false) return;
    showShortsLimitDialog(
      freeLimit: freeVideoLimit,
      onUpgrade: _navigateToSubscription,
      contentType: 'trailers',
    );
  }

  void _navigateToSubscription() {
    Get.toNamed(AppRoutes.subscriptionScreen)?.then((_) async {
      try {
        final subCtrl = Get.find<SubscriptionController>();
        await subCtrl.fetchSubscriptionStatus();
        if (subCtrl.hasActiveSubscription.value) {
          hasReachedLimit.value = false;
          isPremiumUser.value   = true;
          Get.snackbar(
            'upgrade_success'.tr,
            'premium_user_message'.tr,
            snackPosition: SnackPosition.TOP,
            duration: const Duration(seconds: 3),
            backgroundColor: AppColors.primaryGold.withValues(alpha: 0.9),
            colorText: Colors.black,
            margin: const EdgeInsets.all(16),
            icon: const Icon(Icons.check_circle, color: Colors.black),
          );
        }
      } catch (e) {
        debugPrint('❌ [Stories] Subscription check error: $e');
      }
    });
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// LectureSeriesModel
// ═══════════════════════════════════════════════════════════════════════════════
class LectureSeriesModel {
  final String id;
  final String title;
  final String description;
  final bool isActive;
  final List<SeriesPartModel> parts;
  final String thumbnail;
  final String trailerVideo;
  final String mainVideo;

  const LectureSeriesModel({
    required this.id,
    required this.title,
    required this.description,
    required this.isActive,
    required this.parts,
    this.thumbnail   = '',
    this.trailerVideo = '',
    this.mainVideo   = '',
  });

  bool get hasMainVideo    => mainVideo.isNotEmpty;
  bool get hasTrailerVideo => trailerVideo.isNotEmpty;
  bool get hasPlayableVideo => mainVideo.isNotEmpty;

  factory LectureSeriesModel.fromApi(Map<String, dynamic> map) {
    final rawParts        = map['parts'] as List<dynamic>? ?? [];
    final seriesTrailerUrl = _cleanText(map['trailer_video']);
    final seriesMainUrl   = _cleanText(map['main_video']);
    final seriesThumbnail = _cleanText(map['thumbnail']);

    return LectureSeriesModel(
      id: _cleanText(map['id']),
      title: _cleanText(map['title']).isNotEmpty
          ? _cleanText(map['title'])
          : 'unknown_title'.tr,
      description: _cleanText(map['description']),
      isActive:    map['is_active'] as bool? ?? true,
      thumbnail:   seriesThumbnail,
      trailerVideo: seriesTrailerUrl,
      mainVideo:   seriesMainUrl,
      parts: rawParts
          .map((p) => SeriesPartModel.fromApi(
                p as Map<String, dynamic>,
                seriesTrailerUrl: seriesTrailerUrl,
              ))
          .toList()
        ..sort((a, b) => a.partNumber.compareTo(b.partNumber)),
    );
  }

  static String _cleanText(dynamic value) {
    final text = (value ?? '').toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SeriesPartModel
// ═══════════════════════════════════════════════════════════════════════════════
class SeriesPartModel {
  final String id;
  final int partNumber;
  final SeriesVideoModel video;

  const SeriesPartModel({
    required this.id,
    required this.partNumber,
    required this.video,
  });

  factory SeriesPartModel.fromApi(
    Map<String, dynamic> map, {
    String seriesTrailerUrl = '',
  }) {
    final videoMap    = map['video'] as Map<String, dynamic>? ?? {};
    final parsedVideo = SeriesVideoModel.fromApi(videoMap, seriesTrailerUrl: seriesTrailerUrl);
    final partNumber  = map['part_number'] as int? ?? 1;

    final fallbackId = parsedVideo.id.isNotEmpty
        ? 'video_${parsedVideo.id}'
        : 'part_$partNumber';

    return SeriesPartModel(
      id:         map['id']?.toString() ?? fallbackId,
      partNumber: partNumber,
      video:      parsedVideo,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SeriesVideoModel
// ═══════════════════════════════════════════════════════════════════════════════
class SeriesVideoModel {
  final String id;
  final String title;
  final String description;
  final String videoType;
  final String streamUrl;
  final String thumbnail;
  final String trailerVideoStreamUrl;

  const SeriesVideoModel({
    required this.id,
    required this.title,
    required this.description,
    required this.videoType,
    required this.streamUrl,
    required this.thumbnail,
    required this.trailerVideoStreamUrl,
  });

  factory SeriesVideoModel.fromApi(
    Map<String, dynamic> map, {
    String seriesTrailerUrl = '',
  }) {
    final streamUrl = _pick([
      map['stream_url']?.toString(),
      map['video_file']?.toString(),
    ]);
    final thumb = _pick([map['thumbnail']?.toString()]);
    final trailerUrl = _pick([
      map['trailer_video_stream_url']?.toString(),
      map['trailer_video_url']?.toString(),
      seriesTrailerUrl.isNotEmpty ? seriesTrailerUrl : null,
    ]);

    return SeriesVideoModel(
      id:                   LectureSeriesModel._cleanText(map['id']),
      title:                LectureSeriesModel._cleanText(map['title']),
      description:          LectureSeriesModel._cleanText(map['description']),
      videoType:            map['video_type']?.toString() ?? 'long',
      streamUrl:            streamUrl,
      thumbnail:            thumb,
      trailerVideoStreamUrl: trailerUrl,
    );
  }

  static String _pick(List<String?> candidates) {
    for (final s in candidates) {
      if (s != null && s.isNotEmpty) return s;
    }
    return '';
  }
}
