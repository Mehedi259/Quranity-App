// ============================================================================
// HADITH API PROVIDER — Production Ready
// ============================================================================
// Uses fawazahmed0/hadith-api CDN (free, no API key, no rate limit)
//
// Strategy:
//   1. Fetch full collection: /editions/eng-{slug}.min.json (ALL hadiths)
//   2. Fetch Arabic:          /editions/ara-{slug}.min.json
//   3. Group hadiths by reference.book
//   4. Sections/chapters come from metadata.sections
//   5. Everything cached in memory after first load
//
// CDN1: cdn.jsdelivr.net   CDN2: raw.githubusercontent.com
// ============================================================================

import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/network/api_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MODELS
// ─────────────────────────────────────────────────────────────────────────────

class HadithChapter {
  final String bookNumber;
  final int hadithStartNumber;
  final int hadithEndNumber;
  final String nameEnglish;
  final String nameArabic;
  final int totalHadiths;

  const HadithChapter({
    required this.bookNumber,
    required this.hadithStartNumber,
    required this.hadithEndNumber,
    required this.nameEnglish,
    required this.nameArabic,
    this.totalHadiths = 0,
  });
}

class HadithItem {
  final int id;
  final int collectionId;
  final String hadithNumber;
  final String narrator;
  final String textArabic;
  final String textEnglish;
  final String grade;
  final String reference;

  const HadithItem({
    required this.id,
    required this.collectionId,
    required this.hadithNumber,
    required this.narrator,
    required this.textArabic,
    required this.textEnglish,
    required this.grade,
    required this.reference,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// PROVIDER
// ─────────────────────────────────────────────────────────────────────────────

class HadithApiProvider {
  HadithApiProvider._();
  static final HadithApiProvider _instance = HadithApiProvider._();
  factory HadithApiProvider() => _instance;

  /// Collection ID -> API slug
  static const Map<int, String> _slugs = {
    1: 'bukhari',
    2: 'muslim',
    3: 'tirmidhi',
    4: 'abudawud',
    5: 'nasai',
    6: 'ibnmajah',
  };

  late final Dio _dio;
  bool _initialized = false;

  // ── Caches ──────────────────────────────────────────────────────────────────
  // Key: collectionId -> { bookNumber -> List<HadithItem> }
  final Map<int, Map<int, List<HadithItem>>> _hadithCache = {};
  // Key: collectionId -> List<HadithChapter>
  final Map<int, List<HadithChapter>> _chapterCache = {};
  // Prevent duplicate parallel fetches
  final Map<int, Future<void>> _loadingFutures = {};

  void _init() {
    if (_initialized) return;
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 120),
      headers: {
        'Accept': 'application/json',
        'User-Agent': 'QuranityApp/1.0',
      },
    ));
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        requestBody: false,
        responseBody: false,
        logPrint: (o) => debugPrint('[HadithAPI] $o'),
      ));
    }
    _initialized = true;
  }

  String _slug(int id) => _slugs[id] ?? 'bukhari';

  // ══════════════════════════════════════════════════════════════════════════
  // PUBLIC API
  // ══════════════════════════════════════════════════════════════════════════

  /// Returns chapters for collection (empty until ensureCollectionLoaded is called)
  List<HadithChapter> getChapters(int collectionId) {
    return _chapterCache[collectionId] ?? [];
  }

  /// Loads full collection from API. Must be called before getChapters/getHadiths.
  /// Safe to call multiple times — only fetches once.
  Future<void> ensureCollectionLoaded(int collectionId) async {
    if (_hadithCache.containsKey(collectionId)) return;
    if (!_initialized) _init();

    // Prevent duplicate parallel fetches
    if (_loadingFutures.containsKey(collectionId)) {
      await _loadingFutures[collectionId];
      return;
    }

    final future = _fetchFullCollection(collectionId);
    _loadingFutures[collectionId] = future;
    try {
      await future;
    } finally {
      _loadingFutures.remove(collectionId);
    }
  }

  /// Get paginated hadiths for a specific book/chapter
  Future<List<HadithItem>> getHadithsForChapterBilingual({
    required int collectionId,
    required String bookNumber,
    int page = 1,
    int perPage = 20,
  }) async {
    await ensureCollectionLoaded(collectionId);

    final bookNum = int.tryParse(bookNumber) ?? 0;
    final allHadiths = _hadithCache[collectionId]?[bookNum] ?? [];
    if (allHadiths.isEmpty) return [];

    final start = (page - 1) * perPage;
    if (start >= allHadiths.length) return [];
    final end = (start + perPage).clamp(0, allHadiths.length);

    return allHadiths.sublist(start, end);
  }

  /// Total hadiths in a specific book (for hasMore pagination logic)
  int getCachedTotal(int collectionId, String bookNumber) {
    final bookNum = int.tryParse(bookNumber) ?? 0;
    return _hadithCache[collectionId]?[bookNum]?.length ?? -1;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PRIVATE — Fetch & Parse Full Collection
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> _fetchFullCollection(int collectionId) async {
    final slug = _slug(collectionId);
    debugPrint('[HadithAPI] Loading full collection: $slug ...');

    // Fetch English & Arabic in parallel
    final results = await Future.wait([
      _fetchCollectionJson('eng-$slug'),
      _fetchCollectionJson('ara-$slug'),
    ]);

    final engData = results[0];
    final araData = results[1];

    if (engData == null && araData == null) {
      throw Exception(
        'Could not load hadith collection.\n'
        'Please check your internet connection and try again.',
      );
    }

    // ── Parse metadata.sections -> chapter names ────────────────────────────
    final sourceData = engData ?? araData!;
    final metadata = sourceData['metadata'] as Map<String, dynamic>? ?? {};
    final sections = metadata['sections'] as Map<String, dynamic>? ?? {};

    // ── Parse all hadiths ───────────────────────────────────────────────────
    final engHadiths = _extractHadithList(engData);
    final araHadiths = _extractHadithList(araData);

    // Build Arabic lookup: hadithnumber -> arabic text
    final araMap = <int, String>{};
    for (final h in araHadiths) {
      final num = _toInt(h['hadithnumber']);
      final text = (h['text'] ?? '').toString().trim();
      if (num > 0 && text.isNotEmpty) {
        araMap[num] = text;
      }
    }

    // Group English hadiths by reference.book
    final grouped = <int, List<HadithItem>>{};
    for (final h in engHadiths) {
      final hadithNum = _toInt(h['hadithnumber']);
      final ref = h['reference'];
      final bookNum = ref is Map ? _toInt(ref['book']) : 0;
      final engText = (h['text'] ?? '').toString().trim();
      if (hadithNum <= 0 || engText.isEmpty) continue;

      final item = HadithItem(
        id: hadithNum,
        collectionId: collectionId,
        hadithNumber: hadithNum.toString(),
        narrator: _extractNarrator(engText),
        textArabic: araMap[hadithNum] ?? '',
        textEnglish: _cleanText(engText),
        grade: _gradeForCollection(collectionId),
        reference: '${_collectionName(collectionId)} $hadithNum',
      );

      grouped.putIfAbsent(bookNum, () => []);
      grouped[bookNum]!.add(item);
    }

    // Sort hadiths within each book
    for (final list in grouped.values) {
      list.sort((a, b) => a.id.compareTo(b.id));
    }

    // ── Build chapter list from sections ─────────────────────────────────────
    final chapters = <HadithChapter>[];
    final sortedBookNums = grouped.keys.toList()..sort();

    for (final bookNum in sortedBookNums) {
      final hadithsInBook = grouped[bookNum]!;
      final sectionName = sections['$bookNum']?.toString().trim() ??
          'Book $bookNum';

      chapters.add(HadithChapter(
        bookNumber: bookNum.toString(),
        hadithStartNumber: hadithsInBook.first.id,
        hadithEndNumber: hadithsInBook.last.id,
        nameEnglish: sectionName.isNotEmpty ? sectionName : 'Book $bookNum',
        nameArabic: '',
        totalHadiths: hadithsInBook.length,
      ));
    }

    // ── Store in cache ───────────────────────────────────────────────────────
    _hadithCache[collectionId] = grouped;
    _chapterCache[collectionId] = chapters;

    debugPrint(
      '[HadithAPI] Done $slug: '
      '${chapters.length} chapters, '
      '${engHadiths.length} hadiths total',
    );
  }

  /// Fetch full collection JSON from CDN with fallback
  Future<Map<String, dynamic>?> _fetchCollectionJson(String edition) async {
    final urls = ApiConstants.hadithEditionUrls(edition);

    for (final url in urls) {
      try {
        debugPrint('[HadithAPI] Trying: $url');
        final resp = await _dio.get(url);
        if (resp.statusCode == 200 && resp.data != null) {
          final data = _ensureMap(resp.data);
          final hadiths = data['hadiths'];
          if (hadiths is List && hadiths.isNotEmpty) {
            debugPrint(
                '[HadithAPI] OK $edition: ${hadiths.length} hadiths');
            return data;
          }
        }
      } catch (e) {
        debugPrint('[HadithAPI] FAIL $url -> $e');
      }
    }

    debugPrint('[HadithAPI] All CDNs failed for $edition');
    return null;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════════════════

  Map<String, dynamic> _ensureMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }
    return {};
  }

  List<dynamic> _extractHadithList(Map<String, dynamic>? data) {
    if (data == null) return [];
    final hadiths = data['hadiths'];
    if (hadiths is List) return hadiths;
    return [];
  }

  int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is double) return val.toInt();
    return int.tryParse(val.toString()) ?? 0;
  }

  String _extractNarrator(String text) {
    if (text.isEmpty) return '';
    final match = RegExp(
      r"^(Narrated\s+.+?)(?:\s*\([^)]*\)\s*)?:",
      caseSensitive: false,
    ).firstMatch(text);
    if (match != null) return match.group(1)?.trim() ?? '';
    return '';
  }

  String _cleanText(String text) {
    if (text.isEmpty) return '';
    final match = RegExp(
      r"^Narrated\s+.+?(?:\s*\([^)]*\)\s*)?:\s*",
      caseSensitive: false,
    ).firstMatch(text);
    if (match != null) return text.substring(match.end).trim();
    return text.trim();
  }

  String _gradeForCollection(int id) {
    switch (id) {
      case 1: return 'Sahih';
      case 2: return 'Sahih';
      case 3: return 'Hasan';
      case 4: return 'Hasan Sahih';
      case 5: return 'Sahih';
      case 6: return 'Hasan';
      default: return 'Sahih';
    }
  }

  String _collectionName(int id) {
    const names = {
      1: 'Sahih al-Bukhari',
      2: 'Sahih Muslim',
      3: "Jami' at-Tirmidhi",
      4: 'Sunan Abu Dawud',
      5: "Sunan an-Nasa'i",
      6: 'Sunan Ibn Majah',
    };
    return names[id] ?? 'Hadith';
  }

  void clearCache() {
    _hadithCache.clear();
    _chapterCache.clear();
  }
}
