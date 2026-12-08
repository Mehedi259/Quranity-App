// ============================================================================
// QURAN API PROVIDER — Al-Quran Cloud API (Free, No API Key)
// Base URL: https://api.alquran.cloud/v1
// ============================================================================

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/network/api_constants.dart';

class QuranApiProvider {
  QuranApiProvider._();
  static final QuranApiProvider _instance = QuranApiProvider._();
  factory QuranApiProvider() => _instance;

  late final Dio _dio;
  bool _initialized = false;

  void _init() {
    if (_initialized) return;
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.quranBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
        },
      ),
    );

    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        requestBody: false,
        responseBody: false,
        logPrint: (o) => debugPrint('[QuranAPI] $o'),
      ));
    }
    _initialized = true;
  }

  Dio get _d {
    if (!_initialized) _init();
    return _dio;
  }

  // ─── Get all 114 Surahs ──────────────────────────────────────────────────
  // GET /v1/surah
  Future<List<Map<String, dynamic>>> getAllSurahs() async {
    try {
      final response = await _d.get(ApiConstants.quranSurahList);
      final data = response.data;

      if (data['code'] == 200 && data['status'] == 'OK') {
        return List<Map<String, dynamic>>.from(data['data']);
      }
      throw Exception('Failed to load surahs: ${data['status']}');
    } on DioException catch (e) {
      throw Exception('Network error loading surahs: ${e.message}');
    }
  }

  // ─── Get ayahs for a Surah (Arabic + English + Transliteration) ──────────
  // GET /v1/surah/{number}/editions/quran-uthmani,en.sahih,en.transliteration
  Future<Map<String, dynamic>> getSurahDetail(int surahNumber) async {
    try {
      final response = await _d.get(
        ApiConstants.quranSurahDetail(surahNumber),
      );
      final data = response.data;

      if (data['code'] == 200 && data['status'] == 'OK') {
        final editions = List<Map<String, dynamic>>.from(data['data']);
        return {
          'arabic': editions[0],
          'english': editions[1],
          'transliteration': editions[2],
        };
      }
      throw Exception('Failed to load surah detail: ${data['status']}');
    } on DioException catch (e) {
      throw Exception('Network error loading surah detail: ${e.message}');
    }
  }

  // ─── Get full Surah audio URL (Mishary Al-Afasy recitation) ─────────────
  // Al-Quran Cloud provides per-ayah audio. For full surah we stream each
  // ayah mp3 sequentially. Each ayah URL pattern:
  // https://cdn.islamic.network/quran/audio/128/ar.alafasy/{ayahNumber}.mp3
  // ayahNumber is the GLOBAL ayah number (1-6236)
  static String ayahAudioUrl(int globalAyahNumber) {
    return ApiConstants.quranAyahAudioUrl(globalAyahNumber);
  }

  // ─── Get audio edition ayahs (with global ayah numbers) ─────────────────
  // GET /v1/surah/{number}/ar.alafasy — returns per-ayah audio URLs
  Future<List<String>> getSurahAyahAudioUrls(int surahNumber) async {
    try {
      final response = await _d.get(ApiConstants.quranSurahAudio(surahNumber));
      final data = response.data;

      if (data['code'] == 200 && data['status'] == 'OK') {
        final ayahs = List<Map<String, dynamic>>.from(data['data']['ayahs']);
        return ayahs
            .map<String>((a) => a['audio'] as String? ?? '')
            .where((url) => url.isNotEmpty)
            .toList();
      }
      throw Exception('Failed to load audio: ${data['status']}');
    } on DioException catch (e) {
      throw Exception('Network error loading audio: ${e.message}');
    }
  }
}
