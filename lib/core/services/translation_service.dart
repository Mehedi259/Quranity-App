import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../network/api_constants.dart';
import '../network/dio_client.dart';

/// Service that syncs the user's selected language with the backend.
///
/// When the user changes their app language, this service:
///  1. Calls `POST auth/api/translate/` to tell the backend the new language.
///  2. Fires a callback so all data-fetching controllers can re-fetch
///     content in the new language.
class TranslationService extends GetxService {
  final DioClient _client = DioClient();

  /// The language name the backend currently knows about.
  final RxString backendLanguage = 'English'.obs;

  /// Map Flutter locale languageCode → backend language name
  static const Map<String, String> _localeToBackendLang = {
    'en': 'English',
    'ar': 'Arabic',
    'sq': 'Albanian',
  };

  /// Get the backend language name from a Flutter Locale
  static String getBackendLangName(Locale locale) {
    return _localeToBackendLang[locale.languageCode] ?? 'English';
  }

  /// Call the backend translate API to sync the user's preferred language.
  /// Returns `true` on success.
  Future<bool> syncLanguageToBackend(String targetLang) async {
    try {
      final response = await _client.post(
        ApiConstants.translate,
        body: {
          'text': '',  // The API needs a text field
          'target_lang': targetLang,
        },
      );
      debugPrint('✅ [TranslationService] Backend language synced: $response');
      backendLanguage.value = response['language']?.toString() ?? targetLang;
      return true;
    } catch (e) {
      debugPrint('❌ [TranslationService] Sync error: $e');
      return false;
    }
  }

  /// Convenience: sync from a Flutter Locale
  Future<bool> syncLocaleToBackend(Locale locale) {
    final langName = getBackendLangName(locale);
    return syncLanguageToBackend(langName);
  }
}

