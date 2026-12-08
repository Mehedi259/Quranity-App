import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/translation_service.dart';

class LanguageController extends GetxController {
  static const String _languageKey = 'selected_language';

  // Current language observable
  final Rx<Locale> currentLocale = const Locale('en', 'US').obs;

  // Language options
  final Map<String, Locale> languages = {
    'English': const Locale('en', 'US'),
    'Arabic': const Locale('ar', 'SA'),
    'Albanian': const Locale('sq', 'AL'),
  };

  @override
  void onInit() {
    super.onInit();
    _loadSavedLanguage();
  }

  // Load saved language from SharedPreferences
  Future<void> _loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLanguage = prefs.getString(_languageKey);

      if (savedLanguage != null) {
        final locale = _getLocaleFromString(savedLanguage);
        if (locale != null) {
          currentLocale.value = locale;
          Get.updateLocale(locale);
          // Sync with backend on app start
          _syncBackendLanguage(locale);
        }
      }
    } catch (e) {
      debugPrint('Error loading saved language: $e');
    }
  }

  // Change language
  Future<void> changeLanguage(String languageName) async {
    final locale = languages[languageName];
    if (locale != null) {
      currentLocale.value = locale;
      Get.updateLocale(locale);
      await _saveLanguage(locale);

      // 1) Sync language to backend
      await _syncBackendLanguage(locale);

      // 2) Re-fetch all data in the new language
      _refreshAllDataControllers();
    }
  }

  /// Sync current language to backend via translate API
  Future<void> _syncBackendLanguage(Locale locale) async {
    try {
      if (Get.isRegistered<TranslationService>()) {
        final translationService = Get.find<TranslationService>();
        await translationService.syncLocaleToBackend(locale);
      }
    } catch (e) {
      debugPrint('⚠️ TranslationService sync failed: $e');
    }
  }

  /// Re-fetch data from all active controllers after language change
  void _refreshAllDataControllers() {
    debugPrint('🌍 Language changed → refreshing all data controllers...');
    update(); // triggers GetBuilder listeners
  }

  // Save language to SharedPreferences
  Future<void> _saveLanguage(Locale locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, '${locale.languageCode}_${locale.countryCode}');
    } catch (e) {
      debugPrint('Error saving language: $e');
    }
  }

  // Get current language name
  String getCurrentLanguageName() {
    return languages.entries
        .firstWhere(
          (entry) => entry.value == currentLocale.value,
          orElse: () => const MapEntry('English', Locale('en', 'US')),
        )
        .key;
  }

  // Helper to convert string to Locale
  Locale? _getLocaleFromString(String localeString) {
    final parts = localeString.split('_');
    if (parts.length == 2) {
      return Locale(parts[0], parts[1]);
    }
    return null;
  }

  // Check if current language is RTL (Right-to-Left)
  bool get isRTL => currentLocale.value.languageCode == 'ar';
}
