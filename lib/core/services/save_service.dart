// ============================================================================
// SAVE SERVICE — Persists saved Surahs & Hadith collections
// Uses SharedPreferences for local storage
// ============================================================================

import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/Quran/hadith/hadith_collection_model.dart';
import '../../features/Quran/models/surah_model.dart';
// import '../features/Quran/models/surah_model.dart';
// import '../features/Quran/hadith/hadith_collection_model.dart';

class SaveService extends GetxService {
  static const String _savedSurahsKey = 'saved_surahs';
  static const String _savedHadithKey = 'saved_hadiths';

  final RxList<Surah> savedSurahs = <Surah>[].obs;
  final RxList<HadithCollection> savedHadiths = <HadithCollection>[].obs;

  // ── Init ──────────────────────────────────────────────────────────────────
  Future<void> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();

    // Load saved surahs
    final surahJson = prefs.getStringList(_savedSurahsKey) ?? [];
    savedSurahs.value = surahJson
        .map((s) => Surah.fromJson(jsonDecode(s)))
        .toList();

    // Load saved hadiths
    final hadithJson = prefs.getStringList(_savedHadithKey) ?? [];
    savedHadiths.value = hadithJson
        .map((h) => HadithCollection.fromJson(jsonDecode(h)))
        .toList();
  }

  // ── SURAH ─────────────────────────────────────────────────────────────────

  bool isSurahSaved(int surahNumber) =>
      savedSurahs.any((s) => s.number == surahNumber);

  Future<void> toggleSurah(Surah surah) async {
    if (isSurahSaved(surah.number)) {
      savedSurahs.removeWhere((s) => s.number == surah.number);
    } else {
      savedSurahs.add(surah);
    }
    await _persistSurahs();
  }

  Future<void> removeSurah(int surahNumber) async {
    savedSurahs.removeWhere((s) => s.number == surahNumber);
    await _persistSurahs();
  }

  Future<void> _persistSurahs() async {
    final prefs = await SharedPreferences.getInstance();
    final json = savedSurahs.map((s) => jsonEncode(s.toJson())).toList();
    await prefs.setStringList(_savedSurahsKey, json);
  }

  // ── HADITH ────────────────────────────────────────────────────────────────

  bool isHadithSaved(int collectionId) =>
      savedHadiths.any((h) => h.id == collectionId);

  Future<void> toggleHadith(HadithCollection collection) async {
    if (isHadithSaved(collection.id)) {
      savedHadiths.removeWhere((h) => h.id == collection.id);
    } else {
      savedHadiths.add(collection);
    }
    await _persistHadiths();
  }

  Future<void> removeHadith(int collectionId) async {
    savedHadiths.removeWhere((h) => h.id == collectionId);
    await _persistHadiths();
  }

  Future<void> _persistHadiths() async {
    final prefs = await SharedPreferences.getInstance();
    final json = savedHadiths.map((h) => jsonEncode(h.toJson())).toList();
    await prefs.setStringList(_savedHadithKey, json);
  }

  // ── Total count ───────────────────────────────────────────────────────────
  int get totalSaved => savedSurahs.length + savedHadiths.length;

  // ── Clear all (logout) ────────────────────────────────────────────────────
  Future<void> clearAll() async {
    savedSurahs.clear();
    savedHadiths.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedSurahsKey);
    await prefs.remove(_savedHadithKey);
  }
}

