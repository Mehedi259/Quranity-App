import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import 'package:quranity/core/network/video_url_resolver.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PlayingVideosController — HLS-optimized, cross-platform (iOS AVPlayer + Android ExoPlayer)
// ─────────────────────────────────────────────────────────────────────────────
class PlayingVideosController extends GetxController {
  VideoPlayerController? _vc;
  VideoPlayerController? get videoController => _vc;

  // ── Playback state ────────────────────────────────────────────────────────
  final isInitialized   = false.obs;
  final isPlaying       = false.obs;
  final isBuffering     = false.obs;
  final showControls    = true.obs;
  final isMuted         = false.obs;
  final hasVideoStarted = false.obs;
  final isVideoLoading  = false.obs;
  final isFullScreen    = false.obs;
  final isSeeking       = false.obs;
  final isDescriptionExpanded = false.obs;
  final seekDragValue   = 0.0.obs;
  final currentPosition = 0.0.obs;
  final duration        = 0.0.obs;
  final bufferedPosition = 0.0.obs; // Tracks video pre-buffering
  final hasError        = false.obs;
  final errorMsg        = ''.obs;

  Timer? _controlsTimer;
  Timer? _positionTimer;
  int _initToken = 0;

  // Smart-buffering: AVPlayer/ExoPlayer occasionally flip `isBuffering = true`
  // mid-playback when the forward buffer dips below threshold, even though
  // frames keep rendering. We suppress the spinner unless the playback
  // position has actually stalled (no progress for >700ms).
  double _lastSeenPosition = 0.0;
  int _lastPositionAdvanceMs = 0;
  static const int _bufferStallThresholdMs = 700;

  // Init timeout — protects against a stuck manifest/segment fetch hanging the UI.
  static const Duration _initTimeout = Duration(seconds: 20);

  // Retry/backoff for transient HLS manifest/segment failures (common on mobile networks).
  static const int _maxInitRetries = 2;
  static const Duration _retryBaseDelay = Duration(milliseconds: 600);

  // ── Video / series data ───────────────────────────────────────────────────
  final Rx<VideoModel> currentVideo = VideoModel.empty().obs;

  /// ALL parts of the current series (including the now-playing one).
  final List<VideoModel> _allSeriesVideos = [];

  /// Shown in "More Parts" section. Always = _allSeriesVideos − currentVideo.
  final RxList<VideoModel> continueWatching = <VideoModel>[].obs;

  // ── Lifecycle ─────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    try {
      _loadFromArguments();
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error in onInit load: $e');
    }
  }

  @override
  void onClose() {
    try {
      _killEverything();
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error during _killEverything in onClose: $e');
    }

    try {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error resetting system UI overlay: $e');
    }
    super.onClose();
  }

  // ── URL Safety Resolver ───────────────────────────────────────────────────
  String _resolveUrl(String rawUrl, String id) {
    if (rawUrl.isEmpty) return '';
    try {
      final map = {
        'id': id,
        'stream_url': rawUrl,
      };
      return resolveVideoStreamUrl(map);
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error resolving url: $e');
      return rawUrl;
    }
  }

  // ── Load navigation arguments ─────────────────────────────────────────────
  void _loadFromArguments() {
    final args = Get.arguments;
    if (args == null || args['video'] == null) return;

    try {
      // 1. Parse and safely resolve current video URL
      final v = args['video'] as Map;
      final parsedId = (v['id'] ?? '').toString();
      final rawUrl = (v['videoUrl'] ?? '').toString();
      final resolvedUrl = _resolveUrl(rawUrl, parsedId);

      currentVideo.value = VideoModel(
        id:           parsedId,
        title:        (v['title'] ?? 'unknown_title'.tr).toString(),
        channelName:  (v['channelName'] ?? 'app_name'.tr).toString(),
        channelLogo:  (v['channelLogo'] ?? '').toString(),
        description:  (v['description'] ?? '').toString(),
        videoUrl:     resolvedUrl,
        thumbnailUrl: (v['thumbnailUrl'] ?? '').toString(),
      );

      // 2. Parse series parts (passed from StoriesScreen) and safely resolve all URLs
      final rawSeries = args['seriesVideos'];
      if (rawSeries is List && rawSeries.isNotEmpty) {
        final parts = rawSeries
            .whereType<Map>()
            .map((e) {
              final partId = (e['id'] ?? '').toString();
              final partRawUrl = (e['videoUrl'] ?? '').toString();
              final resolvedPartUrl = _resolveUrl(partRawUrl, partId);
              return VideoModel(
                id:           partId,
                title:        (e['title'] ?? '').toString(),
                channelName:  (e['channelName'] ?? 'app_name'.tr).toString(),
                channelLogo:  (e['channelLogo'] ?? '').toString(),
                description:  (e['description'] ?? '').toString(),
                videoUrl:     resolvedPartUrl,
                thumbnailUrl: (e['thumbnailUrl'] ?? '').toString(),
              );
            })
            .where((p) => p.videoUrl.isNotEmpty)
            .toList();

        // Store ALL parts so changeVideo() can rebuild correctly
        _allSeriesVideos
          ..clear()
          ..addAll(parts);

        // Show all parts in the list
        continueWatching.assignAll(parts);
      } else {
        // No series — clear both
        _allSeriesVideos.clear();
        continueWatching.clear();
      }
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error loading arguments: $e');
    }
  }

  // ── Start playing ─────────────────────────────────────────────────────────
  Future<void> startVideo() async {
    if (isVideoLoading.value) return;
    hasError.value = false;
    isVideoLoading.value = true;
    hasVideoStarted.value = false;
    await _initAndPlayWithRetry(currentVideo.value.videoUrl);
  }

  /// Switch to another part.
  void changeVideo(VideoModel video) {
    try {
      _killEverything();

      currentVideo.value = video;
      hasVideoStarted.value = false;
      isVideoLoading.value = true;
      hasError.value = false;
      showControls.value = true;
      isDescriptionExpanded.value = false;

      _initAndPlayWithRetry(video.videoUrl);

      // Ensure all videos remain in the list so the active one shows the border
      continueWatching.assignAll(_allSeriesVideos);
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error changing video: $e');
    }
  }

  void toggleDescriptionExpanded() {
    isDescriptionExpanded.value = !isDescriptionExpanded.value;
  }

  // ── Retry wrapper ──────────────────────────────────────────────────────────
  // HLS manifest/segment fetches occasionally fail transiently on mobile
  // networks (DNS hiccup, TLS handshake timeout, momentary CDN 5xx). Retrying
  // with a short backoff resolves the vast majority without bothering the user.
  Future<void> _initAndPlayWithRetry(String url, {int attempt = 0}) async {
    final myToken = _initToken;
    try {
      await _initAndPlay(url);
    } catch (e) {
      if (_initToken != myToken) return; // superseded by a newer request — drop silently
      if (attempt < _maxInitRetries) {
        final delay = _retryBaseDelay * (attempt + 1);
        debugPrint('🔁 [PlayingVideosController] Retry $attempt for video init after error: $e');
        await Future.delayed(delay);
        if (_initToken != myToken) return;
        await _initAndPlayWithRetry(url, attempt: attempt + 1);
      } else {
        debugPrint('❌ [PlayingVideosController] Giving up after $attempt retries: $e');
        if (_initToken == myToken) {
          isVideoLoading.value = false;
          isInitialized.value = false;
          hasVideoStarted.value = false;
          hasError.value = true;
          errorMsg.value = 'failed_to_load_video_retry';
        }
      }
    }
  }

  // ── Internal: init + play (HLS-optimized, fast start, cross-platform) ─────
  Future<void> _initAndPlay(String url) async {
    if (url.isEmpty) {
      isVideoLoading.value = false;
      hasError.value = true;
      errorMsg.value = 'video_url_missing';
      return;
    }

    final myToken = _initToken;
    isVideoLoading.value = true;

    // Ensure HTTPS — iOS AVPlayer drops custom headers on HTTP→HTTPS redirects,
    // and ExoPlayer on some OEM Android builds blocks cleartext by default.
    final cleanUrl = url.trim().replaceFirst(RegExp(r'^http://'), 'https://');
    final parsedUri = Uri.tryParse(cleanUrl);
    if (parsedUri == null) {
      isVideoLoading.value = false;
      hasError.value = true;
      errorMsg.value = 'failed_to_load_video_retry';
      return;
    }

    final bool isHls = cleanUrl.toLowerCase().contains('.m3u8');

    // ── Headers ──
    // For HLS: do NOT force identity encoding — that slows manifest/segment
    // transfer on both AVPlayer and ExoPlayer. Let the server negotiate
    // normal compression for the (small, text) manifest; media segments are
    // already compressed (TS/fMP4) so encoding negotiation barely matters there.
    // Keep-alive avoids repeated TCP/TLS handshakes between segment requests,
    // which is the single biggest latency win on both platforms.
    //
    // NO Authorization header — the /download endpoint is public and redirects
    // to a presigned S3/CDN URL. Attaching a Bearer token causes AVPlayer (iOS)
    // to forward it through the redirect, and S3 rejects requests carrying both
    // a presigned signature AND an Authorization header (403 / OSStatus -12660).
    final Map<String, String> headers = isHls
        ? {
            'Connection': 'keep-alive',
            'Accept': '*/*',
          }
        : {
            'Connection': 'keep-alive',
            'Accept-Encoding': 'identity',
            'Accept': '*/*',
          };

    debugPrint('🎬 [VIDEO] Playing (${isHls ? "HLS" : "MP4"}): $cleanUrl');

    VideoPlayerController? vc;
    try {
      vc = VideoPlayerController.networkUrl(
        parsedUri,
        httpHeaders: headers,
        // formatHint tells ExoPlayer (Android) to skip content-type sniffing
        // and go straight to the HLS extractor — saves a network round trip
        // before the first segment request. AVPlayer (iOS) ignores this hint
        // and detects HLS from the .m3u8 extension / MIME type automatically,
        // so this is safe on both platforms.
        formatHint: isHls ? VideoFormat.hls : VideoFormat.other,
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );

      // Race init against a timeout so a stalled manifest fetch doesn't hang
      // the UI forever (affects both AVPlayer and ExoPlayer under bad networks).
      await vc.initialize().timeout(_initTimeout);
    } catch (e) {
      try {
        vc?.dispose();
      } catch (_) {}
      rethrow;
    }

    if (_initToken != myToken) {
      try {
        vc.dispose();
      } catch (e) {
        debugPrint('❌ [PlayingVideosController] Error disposing fast-interrupted controller: $e');
      }
      return;
    }

    _vc = vc;

    try {
      await vc.setVolume(isMuted.value ? 0.0 : 1.0);
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error setting initial volume: $e');
    }

    duration.value = vc.value.duration.inMilliseconds / 1000.0;
    currentPosition.value = 0.0;
    seekDragValue.value = 0.0;
    bufferedPosition.value = 0.0;

    // Reset stall detection for this new video
    _lastSeenPosition = 0.0;
    _lastPositionAdvanceMs = DateTime.now().millisecondsSinceEpoch;

    vc.addListener(_onVideoTick);

    isInitialized.value = true;
    isVideoLoading.value = false;
    hasVideoStarted.value = true;
    hasError.value = false;

    // Start playback immediately — both AVPlayer and ExoPlayer buffer the
    // first segment(s) internally and begin rendering as soon as enough data
    // is queued, so there's no benefit to waiting for a full prebuffer here.
    try {
      await vc.play();
      isPlaying.value = true;
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error starting playback: $e');
      isPlaying.value = false;
    }

    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) { if (_initToken == myToken) _updatePosition(); },
    );

    _hideControlsAfterDelay();
  }

  void _killEverything() {
    _initToken++;
    _controlsTimer?.cancel();
    _controlsTimer = null;
    _positionTimer?.cancel();
    _positionTimer = null;
    isSeeking.value = false;

    // Reset observables first to safely update the UI in sync
    isInitialized.value = false;
    isPlaying.value = false;
    isBuffering.value = false;
    currentPosition.value = 0.0;
    duration.value = 0.0;
    bufferedPosition.value = 0.0;

    final vc = _vc;
    _vc = null;

    if (vc != null) {
      try {
        vc.removeListener(_onVideoTick);
      } catch (e) {
        debugPrint('❌ [PlayingVideosController] Error removing listener: $e');
      }

      try {
        vc.pause();
      } catch (e) {
        debugPrint('❌ [PlayingVideosController] Error pausing controller: $e');
      }

      try {
        vc.dispose();
      } catch (e) {
        debugPrint('❌ [PlayingVideosController] Error disposing controller: $e');
      }
    }

    hasError.value = false;
    errorMsg.value = '';
  }

  void _onVideoTick() {
    try {
      final vc = _vc;
      if (vc == null || !vc.value.isInitialized) return;
      isPlaying.value = vc.value.isPlaying;

      // ── Smart buffering: suppress false-positive isBuffering ──
      // AVPlayer (iOS) and ExoPlayer (Android) both flip isBuffering = true
      // when the forward buffer dips below their internal threshold, even
      // though frames keep rendering. We only show the spinner if the
      // playback position has truly stalled (no progress for > _bufferStallThresholdMs).
      final now = DateTime.now().millisecondsSinceEpoch;
      final posNow = vc.value.position.inMilliseconds / 1000.0;

      if ((posNow - _lastSeenPosition).abs() > 0.05) {
        _lastSeenPosition = posNow;
        _lastPositionAdvanceMs = now;
      }

      if (vc.value.isBuffering) {
        final stalledMs = now - _lastPositionAdvanceMs;
        isBuffering.value = stalledMs > _bufferStallThresholdMs;
      } else {
        isBuffering.value = false;
      }

      _updatePosition();

      // Surface playback errors raised asynchronously by the platform player
      // (e.g. segment 404, decoder error) that don't go through _initAndPlay.
      final playerError = vc.value.errorDescription;
      if (playerError != null && !hasError.value) {
        debugPrint('❌ [PlayingVideosController] Player error: $playerError');
        hasError.value = true;
        errorMsg.value = 'failed_to_load_video_retry';
      }
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error in _onVideoTick: $e');
    }
  }

  void _updatePosition() {
    try {
      final vc = _vc;
      if (vc == null || !vc.value.isInitialized) return;
      if (!isSeeking.value) {
        currentPosition.value = vc.value.position.inMilliseconds / 1000.0;
      }
      final d = vc.value.duration.inMilliseconds / 1000.0;
      if (d > 0 && (duration.value - d).abs() > 0.1) duration.value = d;

      // Safe buffering tracking
      if (vc.value.buffered.isNotEmpty && duration.value > 0) {
        final end = vc.value.buffered.last.end.inMilliseconds / 1000.0;
        bufferedPosition.value = end.clamp(0.0, duration.value);
      } else {
        bufferedPosition.value = 0.0;
      }
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error in _updatePosition: $e');
    }
  }

  // ── Playback controls ─────────────────────────────────────────────────────
  void playPause() {
    final vc = _vc;
    if (vc == null || !isInitialized.value) return;
    try {
      if (vc.value.isPlaying) {
        vc.pause();
        isPlaying.value = false;
      } else {
        vc.play();
        isPlaying.value = true;
        _hideControlsAfterDelay();
      }
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error in playPause: $e');
    }
  }

  void seekTo(double seconds) {
    if (!isInitialized.value) return;
    try {
      final clamped = seconds.clamp(0.0, duration.value);
      currentPosition.value = clamped;
      _vc?.seekTo(Duration(milliseconds: (clamped * 1000).toInt()));
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error in seekTo: $e');
    }
  }

  void onSeekStart(double value) {
    if (!isInitialized.value) return;
    isSeeking.value = true;
    seekDragValue.value = value;
    _controlsTimer?.cancel();
  }

  void onSeekChanged(double value) {
    if (!isInitialized.value) return;
    seekDragValue.value = value;
    currentPosition.value = value;
  }

  void onSeekEnd(double value) {
    if (!isInitialized.value) { isSeeking.value = false; return; }
    try {
      currentPosition.value = value;
      _vc?.seekTo(Duration(milliseconds: (value * 1000).toInt())).then((_) {
        isSeeking.value = false;
        _hideControlsAfterDelay();
      }).catchError((e) {
        isSeeking.value = false;
        debugPrint('❌ [PlayingVideosController] Seek promise failure: $e');
      });
    } catch (e) {
      isSeeking.value = false;
      debugPrint('❌ [PlayingVideosController] Error in onSeekEnd: $e');
    }
  }

  void skipForward()  => seekTo(currentPosition.value + 10);
  void skipBackward() => seekTo(currentPosition.value - 10);

  void toggleMute() {
    try {
      isMuted.value = !isMuted.value;
      _vc?.setVolume(isMuted.value ? 0.0 : 1.0);
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error toggling mute: $e');
    }
  }

  void toggleFullScreen() {
    try {
      isFullScreen.value = !isFullScreen.value;
      if (isFullScreen.value) {
        SystemChrome.setPreferredOrientations(
            [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual, overlays: SystemUiOverlay.values);
      }
    } catch (e) {
      debugPrint('❌ [PlayingVideosController] Error toggling full screen: $e');
    }
  }

  void toggleControls() {
    showControls.value = !showControls.value;
    if (showControls.value) _hideControlsAfterDelay();
  }

  void _hideControlsAfterDelay() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 3), () {
      if (isPlaying.value && !isSeeking.value) showControls.value = false;
    });
  }

  String formatDuration(double totalSeconds) {
    final d = Duration(milliseconds: (totalSeconds * 1000).toInt());
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VideoModel
// ─────────────────────────────────────────────────────────────────────────────
class VideoModel {
  final String id;
  final String title;
  final String channelName;
  final String channelLogo;
  final String description;
  final String videoUrl;
  final String thumbnailUrl;

  const VideoModel({
    required this.id,
    required this.title,
    required this.channelName,
    required this.channelLogo,
    required this.description,
    required this.videoUrl,
    required this.thumbnailUrl,
  });

  factory VideoModel.empty() => VideoModel(
      id: '', title: '', channelName: 'app_name'.tr,
      channelLogo: '', description: '', videoUrl: '', thumbnailUrl: '');

  factory VideoModel.fromApi(Map<String, dynamic> map) => VideoModel(
      id:           map['id']?.toString() ?? '',
      title:        map['title']?.toString() ?? 'unknown_title'.tr,
      channelName:  'app_name'.tr,
      channelLogo:  '',
      description:  map['description']?.toString() ?? '',
      videoUrl:     resolveVideoStreamUrl(map),
      thumbnailUrl: map['thumbnail']?.toString() ?? '');
}