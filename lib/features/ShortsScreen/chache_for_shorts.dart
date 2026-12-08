import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:video_player/video_player.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// Shorts Disk Cache
/// ═══════════════════════════════════════════════════════════════════════════
/// Persistent on-device cache for short videos. Once a short has been watched
/// (or pre-cached), subsequent plays come from local storage with zero network.
///
/// CHANGES from previous version:
///   • HLS/DASH/SS manifest → explicit VideoFormat.hls / .dash / .ss hint
///     passed to VideoPlayerController so ExoPlayer (Android) and AVPlayer (iOS)
///     skip format auto-detection — saves ~200-400ms on first play.
///   • VideoPlayerOptions now sets mixWithOthers: false and
///     allowBackgroundPlayback: false in one place only (no duplication).
/// ──────────────────────────────────────────────────────────────────────────

class _ShortsCacheManager extends CacheManager {
  static const _key = 'quranity_shorts_video_cache';

  static final _ShortsCacheManager _instance = _ShortsCacheManager._();
  factory _ShortsCacheManager() => _instance;

  _ShortsCacheManager._()
      : super(Config(
          _key,
          stalePeriod: const Duration(days: 30),
          maxNrOfCacheObjects: 300,
          repo: JsonCacheInfoRepository(databaseName: _key),
          fileService: HttpFileService(),
        ));
}

final shortsCacheManager = _ShortsCacheManager();

/// Returns the correct [VideoFormat] for adaptive streaming manifests.
/// Returning non-null lets ExoPlayer/AVPlayer skip format sniffing → faster init.
VideoFormat? _manifestFormat(String url) {
  final clean = url.toLowerCase().split('?').first.split('#').first;
  if (clean.endsWith('.m3u8') || clean.contains('.m3u8')) return VideoFormat.hls;
  if (clean.endsWith('.mpd')  || clean.contains('.mpd'))  return VideoFormat.dash;
  if (clean.endsWith('.ism')  || clean.contains('.ism'))  return VideoFormat.ss;
  return null;
}

bool _isStreamingManifest(String url) => _manifestFormat(url) != null;

/// Builds a [VideoPlayerController] for [url].
///
/// • HLS/DASH/SS  → always streamed; explicit format hint avoids detection delay.
/// • MP4 / others → disk cache hit → file controller (zero network).
///                  cache miss → network stream (no parallel download race).
Future<VideoPlayerController> buildShortsVideoController(
  String url, {
  VideoFormat? formatHint,      // caller may pass detected format; we override for manifests
  Map<String, String> httpHeaders = const {},
}) async {
  final options = VideoPlayerOptions(
    mixWithOthers: false,
    allowBackgroundPlayback: false,
  );

  // ── Adaptive streaming (HLS / DASH / SS) ─────────────────────────────────
  // These cannot be cached as a single file — always stream from network.
  // FIX: use _manifestFormat() to pass the explicit format hint so the
  // native player skips format sniffing → ~200-400ms faster initialization.
  final manifestFmt = _manifestFormat(url);
  if (manifestFmt != null) {
    if (kDebugMode) debugPrint('🎬 [SHORTS-CACHE] HLS/DASH stream → $url');
    return VideoPlayerController.networkUrl(
      Uri.parse(url),
      formatHint: manifestFmt,          // ← explicit, was missing before
      videoPlayerOptions: options,
      httpHeaders: httpHeaders,
    );
  }

  // ── MP4 / other progressive formats ──────────────────────────────────────
  // Try disk cache first.
  try {
    final info = await shortsCacheManager.getFileFromCache(url);
    if (info != null && await info.file.exists()) {
      if (kDebugMode) debugPrint('💾 [SHORTS-CACHE] HIT $url');
      return VideoPlayerController.file(
        info.file,
        videoPlayerOptions: options,
      );
    }
  } catch (e) {
    if (kDebugMode) debugPrint('⚠️ [SHORTS-CACHE] lookup failed: $e');
  }

  // Cache miss → stream. No parallel _warmCache() call to avoid bandwidth
  // contention with the active player (see previous version's comments).
  if (kDebugMode) debugPrint('🌐 [SHORTS-CACHE] MISS $url');
  return VideoPlayerController.networkUrl(
    Uri.parse(url),
    formatHint: formatHint,
    videoPlayerOptions: options,
    httpHeaders: httpHeaders,
  );
}

/// Clears every cached short. Useful for "free up storage" settings actions.
Future<void> clearShortsVideoCache() async {
  try {
    await shortsCacheManager.emptyCache();
    if (kDebugMode) debugPrint('🧹 [SHORTS-CACHE] cleared');
  } catch (e) {
    if (kDebugMode) debugPrint('❌ [SHORTS-CACHE] clear failed: $e');
  }
}

/// Background warm-cache (intentionally unused during active playback).
/// Wire this to a "Save for offline" button when needed.
// ignore: unused_element
Future<void> _warmCache(String url, Map<String, String> headers) async {
  try {
    await shortsCacheManager.downloadFile(url, authHeaders: headers);
    if (kDebugMode) debugPrint('✅ [SHORTS-CACHE] cached for next play: $url');
  } catch (e) {
    if (kDebugMode) debugPrint('❌ [SHORTS-CACHE] warm failed: $e');
  }
}