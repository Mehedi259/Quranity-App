import 'api_constants.dart';
 
/// Chooses the most reliable streamable URL for video playback.
///
/// Priority:
///   1. Explicit stream_url / trailer_stream_url  → normalize + m3u8 upgrade
///   2. video_file that already ends in .m3u8     → use as-is (normalized)
///   3. video_file /download path                 → append /playlist.m3u8
///   4. Any other video_file                      → normalize for iOS
///   5. ID-only fallback                          → build m3u8 URL from ID
String resolveVideoStreamUrl(Map<String, dynamic> json) {
  final id             = _asString(json['id']);
  final streamUrl      = _asString(json['stream_url']);
  final trailerStream  = _asString(json['trailer_video_stream_url']);
  final trailerVideo   = _asString(json['trailer_video_url']);
  final watchUrl       = _asString(json['watch_url']);
 
  // ── 1. Explicit HLS / stream fields ──────────────────────────────────────
  if (trailerStream.isNotEmpty) return _normalizeForPlayback(trailerStream, id);
  if (trailerVideo.isNotEmpty)  return _normalizeForPlayback(trailerVideo,  id);
  if (streamUrl.isNotEmpty)     return _normalizeForPlayback(streamUrl,     id);
 
  // ── 2. watch_url field ───────────────────────────────────────────────────
  if (watchUrl.isNotEmpty)      return _normalizeForPlayback(watchUrl,      id);
 
  // ── 3. ID-only fallback → build m3u8 URL directly ────────────────────────
  if (id.isNotEmpty) return buildVideoM3u8Url(id);
 
  return '';
}
 
// ─── URL normalisation ────────────────────────────────────────────────────────
 
String _normalizeForPlayback(String rawUrl, String id) {
  var url = _toAbsoluteHttps(rawUrl);
 
  // Already an m3u8 → use as-is
  if (_isM3u8(url)) return url;
 
  // Static /media/videos/ or .webm path → replace with proper download endpoint
  if (_looksLikeStaticMediaPath(url) || url.endsWith('.webm')) {
    return id.isNotEmpty ? buildVideoM3u8Url(id) : url;
  }
 
  // /download path (e.g. https://…/videos/243/download)
  // → append /playlist.m3u8 to get HLS stream
  if (_isDownloadEndpoint(url)) {
    // Avoid double-appending if somehow already present
    return '${url.trimRight()}/playlist.m3u8';
  }
 
  // Unknown URL shape — return as-is (video_player will auto-detect)
  return url;
}
 
// ─── URL builders ─────────────────────────────────────────────────────────────
 
/// Builds the HLS m3u8 playlist URL for a given video ID.
/// e.g. https://api.quranity.app/api/videos/243/download/playlist.m3u8
String buildVideoM3u8Url(String id) {
  if (id.isEmpty) return '';
  final base = _baseUrl();
  return '$base/${ApiConstants.videos}/$id/${ApiConstants.videoDownloadSuffix}/playlist.m3u8';
}
 
/// Builds the raw download URL (used for gallery save / Dio download).
/// e.g. https://api.quranity.app/api/videos/243/download
String buildVideoDownloadUrl(String id) {
  if (id.isEmpty) return '';
  if (id.contains('http://') || id.contains('https://')) return id;
  final base = _baseUrl();
  return '$base/${ApiConstants.videos}/$id/${ApiConstants.videoDownloadSuffix}';
}
 
// ─── Helpers ──────────────────────────────────────────────────────────────────
 
String _baseUrl() {
  final raw = ApiConstants.baseUrl;
  return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
}
 
/// Upgrades http → https and resolves relative paths.
String _toAbsoluteHttps(String url) {
  if (url.startsWith('http://'))  return url.replaceFirst('http://', 'https://');
  if (url.startsWith('https://')) return url;
  // Relative path → prefix with base URL
  final path = url.startsWith('/') ? url : '/$url';
  return '${_baseUrl()}$path';
}
 
bool _isM3u8(String url) {
  final clean = url.toLowerCase().split('?').first.split('#').first;
  return clean.endsWith('.m3u8') || clean.contains('.m3u8');
}
 
/// Matches the backend's /download endpoint pattern.
/// e.g. /api/videos/243/download  (no trailing slash, no extension)
bool _isDownloadEndpoint(String url) {
  final clean = url.toLowerCase().split('?').first.split('#').first;
  // Ends with /download (with or without trailing slash)
  return RegExp(r'/download/?$').hasMatch(clean);
}
 
bool _looksLikeStaticMediaPath(String url) {
  return url.contains('/media/videos/') || url.startsWith('media/videos/');
}
 
String _asString(dynamic value) => value?.toString() ?? '';