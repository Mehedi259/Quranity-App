import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:quranity/features/ShortsScreen/chache_for_shorts.dart';
import 'package:quranity/features/ShortsScreen/shorts_subscriptions/shorts_subscriptions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme/app_colors.dart';
import '../../app/routes/app_routes.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_constants.dart';
import '../../core/network/video_url_resolver.dart';
import '../../core/localization/language_controller.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../settings/account/subscription_screen/subscription_controller.dart';

class ShortsController extends GetxController with WidgetsBindingObserver {
  late final ApiService _apiService;

  /// Active controller for the current visible index.
  VideoPlayerController? get videoController => _pool[currentVideoIndex.value];

  // ─── Observable State ────────────────────────────────────────────────────────
  final isPlaying          = false.obs;
  final isLoading          = false.obs;
  final isFeedLoading      = false.obs;
  final isDownloading      = false.obs;
  final isVideoInitialized = false.obs;
  final isPremiumUser      = false.obs;
  final hasReachedLimit    = false.obs;
  final isBuffering        = false.obs;
  final isScreenVisible    = true.obs;
  final isAppInForeground  = true.obs;
  final loadError          = RxnString();

  final currentVideoIndex = 0.obs;
  final viewedVideoCount  = 0.obs;
  final isSeeking         = false.obs;

  final currentPosition = Duration.zero.obs;
  final totalDuration   = Duration.zero.obs;

  final videos = <VideoModel>[].obs;

  int get freeVideoLimit {
    if (Get.isRegistered<SubscriptionController>()) {
      return Get.find<SubscriptionController>().shortsDailyLimit;
    }
    return 3;
  }
  bool get isContentLocked =>
      AppConfig.kSubscriptionEnabled && hasReachedLimit.value && !isPremiumUser.value;

  bool get _canPlay =>
      !_isDisposed && isScreenVisible.value && isAppInForeground.value;

  // ─── Internal State ──────────────────────────────────────────────────────────
  bool _isDisposed    = false;
  bool _isFetchingFeed = false;

  int _loadGeneration = 0;

  int _lastPositionUpdateMs = 0;
  static const int _positionUpdateIntervalMs = 200;

  Duration _lastSeenPosition     = Duration.zero;
  int      _lastPositionAdvanceMs = 0;
  static const int _bufferStallThresholdMs = 700;

  bool _isLoadingVideo   = false;
  int? _pendingLoadIndex;

  Worker? _langWorker;
  Worker? _subWorker;

  String?       _initialVideoId;
  Future<void>? _ensureReadyInFlight;

  final Set<int>              _precachingIndices = {};
  final Map<int, VideoPlayerController> _pool   = {};
  final Map<int, DateTime>    _failedIndices     = {};
  static const Duration _failureBackoff = Duration(seconds: 60);

  // ─── Tunables ─────────────────────────────────────────────────────────────────
  // CHANGED: timeouts কমানো হয়েছে — HLS manifest সাধারণত ২-৩s এ আসে।
  // ৬০s timeout মানে failure দেরিতে detect হতো।
  static const Duration _mainLoadTimeout  = Duration(seconds: 20); // was 60
  static const Duration _precacheTimeout  = Duration(seconds: 12); // was 35
  static const int      _maxRetryCount    = 2;
  static const int      _maxPoolSize      = 3;

  final Set<String>   _viewedTodayVideoIds = {};

  // ═══════════════════════════════ Lifecycle ═══════════════════════════════════
  @override
  void onInit() {
    super.onInit();
    _apiService = Get.find<ApiService>();
    WidgetsBinding.instance.addObserver(this);

    final args = Get.arguments;
    if (args is Map && args['initialVideoId'] != null) {
      _initialVideoId = args['initialVideoId'].toString();
    }

    if (Get.isRegistered<SubscriptionController>()) {
      final subCtrl = Get.find<SubscriptionController>();
      isPremiumUser.value = subCtrl.hasActiveSubscription.value;
      _subWorker = ever(subCtrl.hasActiveSubscription, (bool v) {
        if (_isDisposed) return;
        isPremiumUser.value = v;
      });
    }

    _bootstrapShorts();

    try {
      final langCtrl = Get.find<LanguageController>();
      _langWorker = ever(langCtrl.currentLocale, (_) {
        if (!_isDisposed) _fetchAllShorts();
      });
    } catch (_) {}
  }

  @override
  void onClose() {
    _isDisposed = true;
    isScreenVisible.value = false;
    _loadGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    _subWorker?.dispose();
    _langWorker?.dispose();
    _disposePool();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (_isDisposed) return;

    if (state == AppLifecycleState.resumed) {
      isAppInForeground.value = true;
      if (isScreenVisible.value && isVideoInitialized.value && !isContentLocked) {
        resumeVideo();
      }
    } else {
      isAppInForeground.value = false;
      pauseVideo();
    }
  }

  void onScreenBecameHidden() {
    if (_isDisposed) return;
    try {
      isScreenVisible.value = false;
      _loadGeneration++;
      pauseVideo();
    } catch (e) {
      debugPrint('❌ [SHORTS] onScreenBecameHidden: $e');
    }
  }

  void onScreenBecameVisible() {
    if (_isDisposed) return;
    try {
      isScreenVisible.value = true;
      if (isVideoInitialized.value && !isContentLocked) resumeVideo();
    } catch (e) {
      debugPrint('❌ [SHORTS] onScreenBecameVisible: $e');
    }
  }

  // ═══════════════════════════ Format helpers ══════════════════════════════════
  VideoFormat? _detectFormat(String url) {
    try {
      final clean = url.toLowerCase().split('?').first.split('#').first;
      if (clean.endsWith('.m3u8') || clean.contains('.m3u8')) return VideoFormat.hls;
      if (clean.endsWith('.mpd')  || clean.contains('.mpd'))  return VideoFormat.dash;
      if (clean.endsWith('.ism')  || clean.contains('.ism'))  return VideoFormat.ss;
      return VideoFormat.other;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, String>> _videoHeaders() async {
    return const <String, String>{
      'Connection'     : 'keep-alive',
      'Accept-Encoding': 'identity',
      'Accept'         : '*/*',
    };
  }

  Future<VideoPlayerController> _buildController(String url) async {
    if (url.startsWith('http://')) {
      url = url.replaceFirst('http://', 'https://');
    }
    return buildShortsVideoController(
      url,
      formatHint: _detectFormat(url),
      httpHeaders: await _videoHeaders(),
    );
  }

  // ═══════════════════════════ Fetch feed ══════════════════════════════════════
  Future<void> _fetchAllShorts({bool clearExistingBeforeLoad = false}) async {
    if (_isDisposed) return;
    if (_isFetchingFeed) return;
    _isFetchingFeed = true;

    try {
      if (clearExistingBeforeLoad) {
        await _disposePool();
        if (_isDisposed) return;
        videos.clear();
        currentVideoIndex.value = 0;
      }

      isFeedLoading.value = true;
      isLoading.value     = true;
      loadError.value     = null;

      final dynamic response = await _apiService.get(
        ApiConstants.videos,
        queryParameters: {'keyword': 'short'},
      );

      if (_isDisposed) return;

      List<dynamic> rawList = [];
      if (response is List) {
        rawList = response;
      } else if (response is Map<String, dynamic>) {
        if (response['data'] is List) {
          rawList = response['data'] as List<dynamic>;
        } else if (response['results'] is List) {
          rawList = response['results'] as List<dynamic>;
        }
      }

      final allVideos = rawList
          .whereType<Map>()
          .map((e) {
            try {
              return VideoModel.fromJson(Map<String, dynamic>.from(e));
            } catch (err) {
              debugPrint('⚠️ [SHORTS] Skipping malformed video: $err');
              return null;
            }
          })
          .whereType<VideoModel>()
          .where((v) => v.videoUrl.isNotEmpty && v.isShort)
          .toList();

      if (_isDisposed) return;
      videos.assignAll(allVideos);

      if (videos.isNotEmpty) {
        var startIndex = 0;
        if (_initialVideoId != null && _initialVideoId!.isNotEmpty) {
          final idx = videos.indexWhere((v) => v.id == _initialVideoId);
          if (idx >= 0) startIndex = idx;
          _initialVideoId = null;
        }

        currentVideoIndex.value = startIndex;

        if (isVideoLockedByQuota(videos[startIndex].id)) {
          hasReachedLimit.value = true;
          Future.microtask(showUpgradeDialogIfNeeded);
        } else {
          hasReachedLimit.value = false;
          await _loadVideo(startIndex);
        }
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] Fetch error: $e');
      if (!_isDisposed) loadError.value = 'failed_to_load_videos';
    } finally {
      _isFetchingFeed = false;
      if (!_isDisposed) {
        isFeedLoading.value = false;
        isLoading.value     = false;
      }
    }
  }

  // ═══════════════════════════ Ensure ready ════════════════════════════════════
  Future<void> ensureShortsReadyAndPlay({
    String? initialVideoId,
    bool    forceRefresh = false,
  }) {
    if (_isDisposed) return Future.value();

    final incomingId = initialVideoId?.trim();
    if (incomingId != null && incomingId.isNotEmpty) {
      _initialVideoId = incomingId;
    }

    if (_ensureReadyInFlight != null) {
      if (incomingId != null && incomingId.isNotEmpty) {
        return _ensureReadyInFlight!.whenComplete(() => ensureShortsReadyAndPlay(
            initialVideoId: incomingId, forceRefresh: forceRefresh));
      }
      return _ensureReadyInFlight!;
    }

    _ensureReadyInFlight = () async {
      if (!_canPlay) return;

      if (forceRefresh || videos.isEmpty) {
        await _fetchAllShorts(clearExistingBeforeLoad: forceRefresh);
        return;
      }

      var targetIndex = currentVideoIndex.value;

      if (_initialVideoId != null && _initialVideoId!.isNotEmpty) {
        final idx = videos.indexWhere((v) => v.id == _initialVideoId);
        if (idx >= 0) {
          targetIndex = idx;
          currentVideoIndex.value = idx;
        }
        _initialVideoId = null;
      }

      targetIndex = targetIndex.clamp(0, videos.length - 1);

      if (isVideoLockedByQuota(videos[targetIndex].id)) {
        hasReachedLimit.value = true;
        pauseVideo();
        Future.microtask(showUpgradeDialogIfNeeded);
        return;
      }

      hasReachedLimit.value = false;
      await _loadVideo(targetIndex);
    }();

    return _ensureReadyInFlight!.whenComplete(() {
      _ensureReadyInFlight = null;
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // NEW: AllShortsScreen থেকে একটা specific video-তে jump করার জন্য।
  // Feed re-fetch ছাড়াই index বদলে সেই video load করে।
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> jumpToVideoById(String videoId) async {
    if (_isDisposed || videoId.isEmpty) return;

    // Feed এখনো load হয়নি → ensureShortsReadyAndPlay দিয়ে load করো
    if (videos.isEmpty) {
      await ensureShortsReadyAndPlay(initialVideoId: videoId);
      return;
    }

    final idx = videos.indexWhere((v) => v.id == videoId);
    if (idx < 0) {
      // Video list-এ নেই → শুধু প্রথম video play করো
      await ensureShortsReadyAndPlay();
      return;
    }

    // Pool-এ আগে থেকে cached → instant activate
    final cached = _pool[idx];
    if (cached != null && cached.value.isInitialized) {
      currentVideoIndex.value = idx;
      _muteAllExcept(idx);
      await _activateFromPool(idx);
      return;
    }

    // Pool miss → load করো
    currentVideoIndex.value  = idx;
    isVideoInitialized.value = false;
    isPlaying.value          = false;
    isBuffering.value        = false;
    loadError.value          = null;
    isLoading.value          = true;
    currentPosition.value    = Duration.zero;
    totalDuration.value      = Duration.zero;
    await _loadVideo(idx);
  }

  // ═══════════════════════════ Computed ════════════════════════════════════════
  double get videoProgress {
    final vc = videoController;
    if (vc == null || !vc.value.isInitialized) return 0.0;
    final total = vc.value.duration.inMilliseconds;
    if (total == 0) return 0.0;
    return (currentPosition.value.inMilliseconds / total).clamp(0.0, 1.0);
  }

  // ═══════════════════════════ Page changed ════════════════════════════════════
  void onPageChanged(int index) {
    if (_isDisposed || videos.isEmpty) return;
    try {
      _loadGeneration++;

      final prevIndex   = currentVideoIndex.value;
      final actualIndex = index.clamp(0, videos.length - 1);

      _muteAllExcept(actualIndex);

      if (prevIndex == videos.length - 1 &&
          actualIndex == 0 &&
          videos.length > 1) {
        final reordered = List<VideoModel>.from(videos)..shuffle(Random());
        videos.assignAll(reordered);
      }

      currentVideoIndex.value = actualIndex;

      isVideoInitialized.value = false;
      isPlaying.value          = false;
      isBuffering.value        = false;
      loadError.value          = null;
      isLoading.value          = true;
      currentPosition.value    = Duration.zero;
      totalDuration.value      = Duration.zero;

      if (isVideoLockedByQuota(videos[actualIndex].id)) {
        hasReachedLimit.value = true;
        pauseVideo();
        Future.delayed(const Duration(milliseconds: 600), showUpgradeDialogIfNeeded);
        return;
      }

      hasReachedLimit.value = false;
      _loadVideo(actualIndex);
    } catch (e) {
      debugPrint('❌ [SHORTS] onPageChanged: $e');
    }
  }

  void _muteAllExcept(int keepIndex) {
    for (final entry in _pool.entries) {
      if (entry.key == keepIndex) continue;
      final vc = entry.value;
      try {
        vc.setVolume(0.0);
        if (vc.value.isPlaying) vc.pause();
      } catch (_) {}
    }
  }

  // ═══════════════════════════ Pool helpers ════════════════════════════════════
  Future<void> _disposePool() async {
    _precachingIndices.clear();
    final controllers = List<VideoPlayerController>.from(_pool.values);
    _pool.clear();
    for (final vc in controllers) {
      try {
        vc.removeListener(_videoListener);
        await vc.pause();
        await vc.dispose();
      } catch (_) {}
    }
    isVideoInitialized.value = false;
    isBuffering.value        = false;
    isPlaying.value          = false;
  }

  void _evictDistant(int currentIdx) {
    final toEvict =
        _pool.keys.where((k) => (k - currentIdx).abs() > 2).toList();
    for (final k in toEvict) {
      final vc = _pool.remove(k);
      vc?.removeListener(_videoListener);
      try { vc?.dispose(); } catch (_) {}
    }
  }

  void _enforcePoolSize({required int keepIndex}) {
    if (_pool.length <= _maxPoolSize) return;
    final sorted = _pool.keys.toList()
      ..sort((a, b) =>
          (a - keepIndex).abs().compareTo((b - keepIndex).abs()));
    while (_pool.length > _maxPoolSize) {
      final farthest = sorted.removeLast();
      if (farthest == keepIndex) continue;
      final vc = _pool.remove(farthest);
      vc?.removeListener(_videoListener);
      try { vc?.dispose(); } catch (_) {}
    }
  }

  void _preCacheNeighbors(int idx) {
    if (_isDisposed) return;
    _schedulePrecacheChain([idx + 1, idx - 1], gen: _loadGeneration);
  }

  void _schedulePrecacheChain(List<int> queue, {required int gen}) {
    if (_isDisposed) return;
    if (queue.isEmpty) return;

    Future.delayed(const Duration(milliseconds: 300), () async {
      if (_isDisposed || gen != _loadGeneration) return;
      final n    = queue.first;
      final rest = queue.sublist(1);

      final valid = n >= 0 &&
          n < videos.length &&
          !_pool.containsKey(n) &&
          !_precachingIndices.contains(n) &&
          !isVideoLockedByQuota(videos[n].id);

      if (valid) await _preCacheBackground(n);
      if (_isDisposed || gen != _loadGeneration) return;
      _schedulePrecacheChain(rest, gen: gen);
    });
  }

  Future<void> _preCacheBackground(int index) async {
    if (_isDisposed) return;
    if (index < 0 || index >= videos.length) return;
    if (_pool.containsKey(index)) return;
    if (_precachingIndices.contains(index)) return;
    if (_isRecentlyFailed(index)) return;

    _precachingIndices.add(index);
    final genAtStart = _loadGeneration; 

    VideoPlayerController? ctrl;
    try {
      final url = videos[index].videoUrl;
      if (url.isEmpty) return;

      ctrl = await _buildController(url);

      await ctrl.initialize().timeout(
        _precacheTimeout,
        onTimeout: () => throw TimeoutException('Precache timeout'),
      );

      if (_isDisposed ||
          genAtStart != _loadGeneration ||
          (index - currentVideoIndex.value).abs() > 2 ||
          _pool.containsKey(index)) {
        try { await ctrl.dispose(); } catch (_) {}
        return;
      }

      await ctrl.setLooping(true);
      await ctrl.setVolume(0.0);
      _pool[index] = ctrl;
      debugPrint('✅ [POOL] Precached index $index');

      if (currentVideoIndex.value == index &&
          !isVideoInitialized.value &&
          _canPlay) {
        _activateFromPool(index);
      }
    } catch (e) {
      debugPrint('⚠️ [POOL] Precache failed index $index: $e');
      final s = e.toString().toLowerCase();
      if (_isServerSideError(s)) {
        _failedIndices[index] = DateTime.now();
      }
      if (ctrl != null) {
        try { await ctrl.dispose(); } catch (_) {}
      }
    } finally {
      _precachingIndices.remove(index);
    }
  }

  bool _isServerSideError(String errStr) {
    return errStr.contains('http 4') ||
        errStr.contains('http 5') ||
        errStr.contains('403') ||
        errStr.contains('404') ||
        errStr.contains('500') ||
        errStr.contains('-16847') ||
        errStr.contains('response code: 4') ||
        errStr.contains('response code: 5');
  }

  bool _isRecentlyFailed(int index) {
    final at = _failedIndices[index];
    if (at == null) return false;
    if (DateTime.now().difference(at) > _failureBackoff) {
      _failedIndices.remove(index);
      return false;
    }
    return true;
  }

  // ═══════════════════════════ Core load (pool-aware) ══════════════════════════
  Future<void> _loadVideo(int index, {int retryCount = 0}) async {
    if (_isDisposed) return;
    if (index < 0 || index >= videos.length) return;
    if (!_canPlay) return;

    if (_isLoadingVideo) {
      _pendingLoadIndex = index;
      return;
    }
    _isLoadingVideo = true;

    final myGen = ++_loadGeneration;

    VideoPlayerController? newCtrl;

    try {
      // ── Pool hit ──────────────────────────────────────────────────────────
      final cached = _pool[index];
      if (cached != null && cached.value.isInitialized) {
        if (_isDisposed || myGen != _loadGeneration) return;
        _activateFromPool(index);
        return;
      }

      // ── Fresh network load ────────────────────────────────────────────────
      isLoading.value          = true;
      isPlaying.value          = false;
      isVideoInitialized.value = false;
      isBuffering.value        = false;
      currentPosition.value    = Duration.zero;
      totalDuration.value      = Duration.zero;
      loadError.value          = null;

      for (final e in _pool.entries) {
        if (e.key != index) {
          try {
            e.value.removeListener(_videoListener);
            await e.value.setVolume(0.0);
            await e.value.pause();
          } catch (_) {}
        }
      }

      if (_isDisposed || myGen != _loadGeneration) return;

      if (_pool.containsKey(index)) {
        final old = _pool.remove(index);
        old?.removeListener(_videoListener);
        try { await old?.pause(); await old?.dispose(); } catch (_) {}
      }

      await Future.delayed(const Duration(milliseconds: 20));
      if (_isDisposed || myGen != _loadGeneration || !_canPlay) {
        if (!_isDisposed && myGen == _loadGeneration) isLoading.value = false;
        return;
      }

      final url = videos[index].videoUrl;
      if (url.isEmpty) throw Exception('empty_url');

      newCtrl = await _buildController(url);

      await newCtrl.initialize().timeout(
        _mainLoadTimeout,
        onTimeout: () => throw TimeoutException('Video load timeout'),
      );

      if (_isDisposed || myGen != _loadGeneration || !_canPlay) {
        debugPrint('🚫 [SHORTS] Stale load discarded for index=$index (gen $myGen vs $_loadGeneration)');
        try { await newCtrl.dispose(); } catch (_) {}
        newCtrl = null;
        if (!_isDisposed && myGen == _loadGeneration) isLoading.value = false;
        return;
      }

      if (!newCtrl.value.isInitialized) throw Exception('controller_not_initialized');
      if (newCtrl.value.hasError) throw Exception(newCtrl.value.errorDescription ?? 'init_error');

      await newCtrl.setLooping(true);
      _pool[index] = newCtrl;
      _enforcePoolSize(keepIndex: index);
      newCtrl = null;

      if (!_isDisposed &&
          myGen == _loadGeneration &&
          _canPlay &&
          currentVideoIndex.value == index) {
        _activateFromPool(index);
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] Load error index=$index retry=$retryCount: $e');

      if (newCtrl != null) {
        try { await newCtrl.dispose(); } catch (_) {}
      }

      if (_isDisposed) return;
      if (myGen != _loadGeneration) return;

      isLoading.value          = false;
      isPlaying.value          = false;
      isVideoInitialized.value = false;
      isBuffering.value        = false;
      _isLoadingVideo          = false;

      final errStr = e.toString().toLowerCase();

      // If the backend blocked the video stream with a 403 Forbidden, it means
      // the quota is exhausted. We must trigger the paywall explicitly here.
      if (errStr.contains('forbidden') || errStr.contains('http 403') || errStr.contains('response code: 403')) {
        hasReachedLimit.value = true;
        if (isVideoLockedByQuota(videos[index].id)) {
          Future.microtask(showUpgradeDialogIfNeeded);
        }
      }

      final isServerError = _isServerSideError(errStr);

      if (isServerError) _failedIndices[index] = DateTime.now();

      if (!isServerError &&
          retryCount < _maxRetryCount &&
          _canPlay &&
          myGen == _loadGeneration) {
        final delay = Duration(milliseconds: 800 * (retryCount + 1));
        await Future.delayed(delay);
        if (_isDisposed || !_canPlay || myGen != _loadGeneration) return;
        return _loadVideo(index, retryCount: retryCount + 1);
      }

      loadError.value = _mapErrorToKey(e);
      return;
    } finally {
      if (_isLoadingVideo) _isLoadingVideo = false;
      final pending = _pendingLoadIndex;
      _pendingLoadIndex = null;
      if (pending != null &&
          pending != index &&
          !_isDisposed &&
          _canPlay) {
        _loadVideo(pending);
      }
    }
  }

  String? _mapErrorToKey(Object e) {
    final s = e.toString().toLowerCase();
    if (s.contains('http 5') ||
        s.contains('response code: 5') ||
        s.contains('internal server error') || s.contains('bad gateway') ||
        s.contains('service unavailable') ||
        s.contains('not found')) {
      return 'server_error';
    }
    
    // Ignore 403 Forbidden. The video player hits this instantly when the
    // user's quota is exhausted. We return null so a "Server Error" text 
    // doesn't briefly flash on the screen while the separate check-access 
    // API is processing and preparing to show the paywall popup.
    if (s.contains('forbidden') || s.contains('http 403') || s.contains('response code: 403')) {
      return null;
    }
    
    if (s.contains('http 4') || s.contains('response code: 4')) {
      return 'server_error';
    }
    if (s.contains('timeout'))      return 'video_load_timeout';
    if (s.contains('format') || s.contains('source')) return 'server_error';
    if (s.contains('socket') || s.contains('connection') || s.contains('network')) {
      return 'no_internet_connection';
    }
    if (s.contains('empty_url')) return 'video_unavailable';
    return 'failed_to_load_videos';
  }

  Future<void> _activateFromPool(int index) async {
    if (_isDisposed) return;

    final vc = _pool[index];
    if (vc == null || !vc.value.isInitialized) return;

    vc.removeListener(_videoListener);
    vc.addListener(_videoListener);

    for (final e in _pool.entries) {
      if (e.key != index) {
        try {
          e.value.removeListener(_videoListener);
          await e.value.setVolume(0.0);
          await e.value.pause();
        } catch (_) {}
      }
    }

    if (_isDisposed) return;

    if (currentVideoIndex.value != index) {
      try {
        await vc.setVolume(0.0);
        await vc.pause();
      } catch (_) {}
      return;
    }

    isVideoInitialized.value = true;
    totalDuration.value      = vc.value.duration;
    isLoading.value          = false;
    isBuffering.value        = false;
    currentPosition.value    = Duration.zero;
    loadError.value          = null;

    _lastSeenPosition      = Duration.zero;
    _lastPositionAdvanceMs = DateTime.now().millisecondsSinceEpoch;

    if (isVideoLockedByQuota(videos[index].id)) {
      hasReachedLimit.value = true;
      try { vc.pause(); } catch (_) {}
      isPlaying.value = false;
      Future.microtask(showUpgradeDialogIfNeeded);
    } else {
      hasReachedLimit.value = false;
      if (_canPlay) {
        try {
          await vc.setVolume(1.0);
          await vc.seekTo(Duration.zero);
          await vc.play();
          isPlaying.value = true;
          _markVideoViewed(videos[index].id);
        } catch (e) {
          debugPrint('❌ [SHORTS] Activate play error: $e');
        }
      }
    }

    _evictDistant(index);
    _preCacheNeighbors(index);
  }

  // ═══════════════════════════ Video listener ══════════════════════════════════
  void _videoListener() {
    if (_isDisposed) return;
    final vc = videoController;
    if (vc == null || !vc.value.isInitialized || !isVideoInitialized.value) return;

    final buffering = vc.value.isBuffering;
    final playing   = vc.value.isPlaying;
    final pos       = vc.value.position;
    final nowMs     = DateTime.now().millisecondsSinceEpoch;

    if (pos != _lastSeenPosition) {
      _lastSeenPosition      = pos;
      _lastPositionAdvanceMs = nowMs;
    }

    final stalledMs = nowMs - _lastPositionAdvanceMs;
    final reallyBuffering = (buffering && playing && stalledMs > _bufferStallThresholdMs) ||
        (buffering && !playing);
    if (isBuffering.value != reallyBuffering) isBuffering.value = reallyBuffering;

    if (vc.value.hasError) {
      debugPrint('❌ [SHORTS] Playback error: ${vc.value.errorDescription}');
      isLoading.value          = false;
      isPlaying.value          = false;
      isVideoInitialized.value = false;
      isBuffering.value        = false;
      loadError.value = _mapErrorToKey(vc.value.errorDescription ?? 'playback_error');
      return;
    }

    if (isSeeking.value) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastPositionUpdateMs >= _positionUpdateIntervalMs) {
      currentPosition.value = vc.value.position;
      _lastPositionUpdateMs = now;
    }

    if (isPlaying.value != playing && !isSeeking.value) {
      if (!playing && vc.value.position == Duration.zero) return;
      isPlaying.value = playing;
    }
  }

  // ═══════════════════════════ Playback controls ═══════════════════════════════
  Future<void> togglePlayPause() async {
    if (_isDisposed) return;
    if (isContentLocked) { showUpgradeDialogIfNeeded(); return; }
    final vc = videoController;
    if (vc == null || !isVideoInitialized.value || isLoading.value) return;
    try {
      if (vc.value.isPlaying) {
        await vc.pause();
        isPlaying.value = false;
      } else {
        if (!_canPlay) return;
        await vc.play();
        isPlaying.value = true;
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] Toggle play/pause: $e');
    }
  }

  Future<void> pauseVideo() async {
    try {
      final vc = videoController;
      if (vc != null) {
        await vc.pause();
        await vc.setVolume(0.0);
        if (!_isDisposed) {
          isPlaying.value   = false;
          isBuffering.value = false;
        }
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] Pause: $e');
    }
  }

  Future<void> resumeVideo() async {
    if (_isDisposed || !_canPlay) return;
    try {
      final vc = videoController;
      if (vc != null && isVideoInitialized.value) {
        await vc.setVolume(1.0);
        await vc.play();
        isPlaying.value = true;
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] Resume: $e');
    }
  }

  Future<void> retryCurrentVideo() async {
    if (_isDisposed || videos.isEmpty) return;
    final index = currentVideoIndex.value;
    _failedIndices.remove(index);
    await _loadVideo(index);
  }

  // ═══════════════════════════ Seek ════════════════════════════════════════════
  Future<void> seekTo(double progress) async {
    if (_isDisposed || isContentLocked) return;
    final vc = videoController;
    if (vc == null || !vc.value.isInitialized) return;
    final total = vc.value.duration.inMilliseconds;
    if (total == 0) return;
    try {
      final target = Duration(
          milliseconds: (total * progress.clamp(0.0, 1.0)).toInt());
      currentPosition.value = target;
      await vc.seekTo(target);
    } catch (e) {
      debugPrint('❌ [SHORTS] Seek: $e');
    }
  }

  void onSeekStart() {
    if (_isDisposed) return;
    isSeeking.value = true;
  }

  Future<void> onSeekEnd(double progress) async {
    if (_isDisposed) return;
    if (isContentLocked) {
      isSeeking.value = false;
      showUpgradeDialogIfNeeded();
      return;
    }
    try {
      await seekTo(progress);
      isSeeking.value = false;
      final vc = videoController;
      if (vc != null && vc.value.isInitialized && !vc.value.isPlaying && _canPlay) {
        await vc.play();
        isPlaying.value = true;
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] SeekEnd: $e');
      isSeeking.value = false;
    }
  }

  // ═══════════════════════════ Daily limit logic ═══════════════════════════════
  Future<void> _bootstrapShorts() async {
    await _restoreDailyViewState();
    if (_isDisposed) return;
    await ensureShortsReadyAndPlay();
  }

  String _todayStamp() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<String> _getDailyViewedDateKey() async {
    final userId = await Get.find<StorageService>().getUserId() ?? 'anonymous';
    return 'shorts_daily_viewed_date_$userId';
  }

  Future<String> _getDailyViewedIdsKey() async {
    final userId = await Get.find<StorageService>().getUserId() ?? 'anonymous';
    return 'shorts_daily_viewed_ids_$userId';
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
      debugPrint('❌ [SHORTS] Restore state error: $e');
    }
    await _checkAccessApiAndConsume(consume: false);
  }

  void resetLimitState() {
    _viewedTodayVideoIds.clear();
    hasReachedLimit.value = false;
    _restoreDailyViewState();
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
      debugPrint('❌ [SHORTS] Persist state error: $e');
    }
  }

  bool canOpenVideoWithFreeQuota(String videoId) {
    if (!AppConfig.kSubscriptionEnabled) return true;
    if (isPremiumUser.value) return true;
    if (_viewedTodayVideoIds.contains(videoId)) return true;
    if (hasReachedLimit.value) return false;
    return true;
  }

  bool isVideoLockedByQuota(String videoId) => !canOpenVideoWithFreeQuota(videoId);

  List<String> getViewedVideoIds() => _viewedTodayVideoIds.toList();

  void _markVideoViewed(String videoId) {
    if (videoId.isEmpty || isPremiumUser.value || _isDisposed) return;
    final added = _viewedTodayVideoIds.add(videoId);
    if (!added) return;

    // Call API to consume limit and verify access on backend
    _persistDailyViewState();
    _checkAccessApiAndConsume(consume: true);
  }

  Future<void> _checkAccessApiAndConsume({bool consume = true}) async {
    if (!AppConfig.kSubscriptionEnabled || isPremiumUser.value || _isDisposed) return;
    try {
      final response = await _apiService.post(
        ApiConstants.subscriptionCheckAccess,
        body: {
          "feature": "shorts_watch",
          "consume": consume
        },
      );
      if (response != null && response is Map<String, dynamic>) {
        final allowed = response['allowed'] == true;
        viewedVideoCount.value = response['used'] ?? viewedVideoCount.value;
        
        if (!allowed) {
          hasReachedLimit.value = true;
          if (consume) {
            pauseVideo();
            Future.microtask(showUpgradeDialogIfNeeded);
          }
        } else {
          hasReachedLimit.value = false;
        }
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] API check-access error: $e');
    }
  }

  // ═══════════════════════════ Subscription dialog ═════════════════════════════
  void showUpgradeDialogIfNeeded() {
    if (!AppConfig.kSubscriptionEnabled) return;
    if (_isDisposed) return;
    if (!isContentLocked) return;
    if (Get.isBottomSheetOpen ?? false) return;
    showShortsLimitDialog(
        freeLimit: freeVideoLimit, onUpgrade: _navigateToSubscription);
  }

  Future<void> _navigateToSubscription() async {
    await Get.toNamed(AppRoutes.subscriptionScreen);
    if (_isDisposed) return;
    try {
      final subCtrl = Get.find<SubscriptionController>();
      await subCtrl.fetchSubscriptionStatus();
      if (_isDisposed) return;
      if (subCtrl.hasActiveSubscription.value) {
        hasReachedLimit.value = false;
        _isLoadingVideo       = false;
        isPremiumUser.value   = true;
        resumeVideo();
        Get.snackbar(
          'upgrade_success'.tr, 'premium_user_message'.tr,
          snackPosition:   SnackPosition.TOP,
          duration:        const Duration(seconds: 3),
          backgroundColor: AppColors.primaryGold.withValues(alpha: 0.9),
          colorText:       Colors.black,
          margin:          const EdgeInsets.all(16),
          icon: const Icon(Icons.check_circle, color: Colors.black),
        );
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] Subscription check: $e');
    }
  }

  // ═══════════════════════════ Download ════════════════════════════════════════
  Future<bool> _ensureDownloadPermission() async {
    if (GetPlatform.isIOS) {
      final add = await Permission.photosAddOnly.request();
      if (add.isGranted || add.isLimited) return true;
      final full = await Permission.photos.request();
      if (full.isGranted || full.isLimited) return true;
      if (full.isPermanentlyDenied) openAppSettings();
      return false;
    }

    if (GetPlatform.isAndroid) {
      // Only legacy storage (Android ≤ 9) needs a runtime grant to save into
      // the gallery; newer versions write via MediaStore without permission.
      // READ_MEDIA_VIDEO is intentionally not requested (Play photo/video policy).
      final results = await [
        Permission.storage,
      ].request();
      final granted = results.values.any((s) => s.isGranted || s.isLimited);
      if (!granted) {
        final anyPermanentlyDenied =
            results.values.any((s) => s.isPermanentlyDenied);
        if (anyPermanentlyDenied) openAppSettings();
      }
      return true;
    }
    return true;
  }

  Future<void> _downloadToPath(String url, String savePath, {String? token}) async {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 5),
    ));
    if (token != null && token.isNotEmpty) {
      dio.options.headers['Authorization'] =
          '${ApiConstants.bearerPrefix}$token';
    }
    await dio.download(url, savePath, onReceiveProgress: (r, t) {
      if (t > 0) debugPrint('📥 ${(r / t * 100).toStringAsFixed(0)}%');
    });
  }

  Future<void> downloadCurrentVisibleVideo() async {
    if (videos.isEmpty) {
      Get.snackbar('error'.tr, 'no_videos_available'.tr,
          snackPosition:   SnackPosition.TOP,
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          colorText:       Colors.white);
      return;
    }
    await downloadVideo(
        videos[currentVideoIndex.value.clamp(0, videos.length - 1)]);
  }

  Future<void> downloadVideo(VideoModel video) async {
    try {
      if (isDownloading.value) return;
      isDownloading.value = true;

      final granted = await _ensureDownloadPermission();
      if (!granted) {
        Get.snackbar('error'.tr, 'storage_permission_required'.tr,
            snackPosition:   SnackPosition.TOP,
            backgroundColor: Colors.orange.withValues(alpha: 0.9),
            colorText:       Colors.white,
            duration:        const Duration(seconds: 3),
            margin:          const EdgeInsets.all(16));
        return;
      }

      final dir = GetPlatform.isIOS
          ? await getApplicationDocumentsDirectory()
          : await getTemporaryDirectory();

      final fileName =
          'quranity_${video.id}_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final savePath = '${dir.path}/$fileName';

      final dlUrl = video.downloadUrl.isNotEmpty
          ? video.downloadUrl
          : buildVideoDownloadUrl(video.id);

      Get.snackbar('downloading'.tr, 'video_download_started'.tr,
          snackPosition:   SnackPosition.TOP,
          backgroundColor: Colors.blue.withValues(alpha: 0.8),
          colorText:       Colors.white,
          duration:        const Duration(seconds: 2),
          margin:          const EdgeInsets.all(16));

      final token = await Get.find<StorageService>().getAccessToken();
      try {
        await _downloadToPath(dlUrl, savePath, token: token);
      } on DioException catch (e) {
        final code = e.response?.statusCode ?? 0;
        if (token != null && token.isNotEmpty && code == 401) {
          await _downloadToPath(dlUrl, savePath);
        } else if ([301, 302, 307, 308, 404, 405].contains(code)) {
          await _downloadToPath('$dlUrl/', savePath, token: token);
        } else {
          rethrow;
        }
      }

      final saveFileName =
          'quranity_${video.id}_${DateTime.now().millisecondsSinceEpoch}.mp4';

      final result = await SaverGallery.saveFile(
        filePath: savePath,
        fileName: saveFileName,
        androidRelativePath: 'Movies/Quranity',
        skipIfExists: false,
      );

      if (result.isSuccess) {
        Get.snackbar('success'.tr, 'video_downloaded_success'.tr,
            snackPosition:   SnackPosition.BOTTOM,
            backgroundColor: Colors.green.withValues(alpha: 0.9),
            colorText:       Colors.white,
            duration:        const Duration(seconds: 3),
            margin:          const EdgeInsets.all(16),
            icon:            const Icon(Icons.check_circle, color: Colors.white));
      } else {
        throw Exception('Gallery save failed: ${result.errorMessage}');
      }
    } catch (e) {
      debugPrint('❌ [SHORTS] Download: $e');
      Get.snackbar('error'.tr, 'download_failed'.tr,
          snackPosition:   SnackPosition.TOP,
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          colorText:       Colors.white,
          duration:        const Duration(seconds: 3),
          margin:          const EdgeInsets.all(16));
    } finally {
      isDownloading.value = false;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Video Model
// ═══════════════════════════════════════════════════════════════════════════════
class VideoModel {
  final String id;
  final String videoUrl;
  final String thumbnail;
  final String channelName;
  final String description;
  final String videoType;
  final String downloadUrl;

  const VideoModel({
    required this.id,
    required this.videoUrl,
    required this.thumbnail,
    required this.channelName,
    required this.description,
    required this.videoType,
    required this.downloadUrl,
  });

  bool get isShort {
    final t = videoType.toLowerCase();
    return t == 'short' || t == 'shorts';
  }

  factory VideoModel.fromJson(Map<String, dynamic> json) {
    return VideoModel(
      id:          json['id']?.toString() ?? '',
      videoUrl:    resolveVideoStreamUrl(json),
      thumbnail:   json['thumbnail']?.toString() ?? '',
      channelName: 'app_name'.tr,
      description: json['title']?.toString() ?? '',
      videoType:   json['video_type']?.toString() ?? '',
      downloadUrl: json['download']?.toString() ?? '',
    );
  }
}