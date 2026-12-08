import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Handles all local persistent storage:
/// - Tokens          → FlutterSecureStorage (encrypted)
/// - User profile    → SharedPreferences (plain, non-sensitive)
/// - App preferences → SharedPreferences
class StorageService extends GetxService {
  // ─── Keys ───────────────────────────────────────────────────────────────────
  static const String _keyAccessToken    = 'access_token';
  static const String _keyRefreshToken   = 'refresh_token';
  static const String _keyUserId         = 'user_id';
  static const String _keyUserEmail      = 'user_email';
  static const String _keyUserFullName   = 'user_full_name';
  static const String _keyUserPicture    = 'user_picture';
  static const String _keyIsLoggedIn     = 'is_logged_in';
  static const String _keyOnboardingSeen = 'onboarding_seen';
  static const String _keyLanguage       = 'app_language';
  static const String _keyThemeMode      = 'theme_mode';
  static const String _keyChatDisclaimer = 'chat_disclaimer_seen';
  static const String _keyRememberEmail  = 'remember_me_email';
  static const String _keyChatCount      = 'chat_count';
  static const String _keyChatCountDate  = 'chat_count_date';

  late final FlutterSecureStorage _secureStorage;
  late final SharedPreferences _prefs;

  // ─── Init ───────────────────────────────────────────────────────────────────
  Future<StorageService> init() async {
    try {
      _secureStorage = const FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
        iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
      );
      _prefs = await SharedPreferences.getInstance();
      return this;
    } catch (e) {
      debugPrint('⚠️ [STORAGE] Init error: $e');
      // Fallback: create storage without secure options
      _secureStorage = const FlutterSecureStorage();
      _prefs = await SharedPreferences.getInstance();
      return this;
    }
  }

  // ─── Access Token ───────────────────────────────────────────────────────────
  Future<void> saveAccessToken(String token) async =>
      _secureStorage.write(key: _keyAccessToken, value: token);

  Future<String?> getAccessToken() async =>
      _secureStorage.read(key: _keyAccessToken);

  Future<void> deleteAccessToken() async =>
      _secureStorage.delete(key: _keyAccessToken);

  // ─── Refresh Token ──────────────────────────────────────────────────────────
  Future<void> saveRefreshToken(String token) async =>
      _secureStorage.write(key: _keyRefreshToken, value: token);

  Future<String?> getRefreshToken() async =>
      _secureStorage.read(key: _keyRefreshToken);

  Future<void> deleteRefreshToken() async =>
      _secureStorage.delete(key: _keyRefreshToken);

  // ─── User Info (saved to SharedPreferences — non-sensitive) ────────────────
  Future<void> saveUserId(String id) async =>
      _secureStorage.write(key: _keyUserId, value: id);

  Future<String?> getUserId() async =>
      _secureStorage.read(key: _keyUserId);

  Future<void> saveUserEmail(String email) async {
    await _secureStorage.write(key: _keyUserEmail, value: email);
    await _prefs.setString(_keyUserEmail, email);
  }

  Future<String?> getUserEmail() async =>
      _secureStorage.read(key: _keyUserEmail);

  /// Sync getter — reads from SharedPreferences (fast, for UI restore)
  String get userEmail => _prefs.getString(_keyUserEmail) ?? '';

  // Full name — stored in SharedPreferences (fast read, non-sensitive)
  Future<void> saveUserFullName(String name) async =>
      _prefs.setString(_keyUserFullName, name);

  String get userFullName => _prefs.getString(_keyUserFullName) ?? '';

  // Profile picture URL
  Future<void> saveUserPicture(String url) async =>
      _prefs.setString(_keyUserPicture, url);

  String? get userPicture => _prefs.getString(_keyUserPicture);

  // ─── Login State ────────────────────────────────────────────────────────────
  Future<void> setLoggedIn(bool value) async =>
      _prefs.setBool(_keyIsLoggedIn, value);

  bool get isLoggedIn => _prefs.getBool(_keyIsLoggedIn) ?? false;

  // ─── Onboarding ─────────────────────────────────────────────────────────────
  Future<void> setOnboardingSeen(bool value) async =>
      _prefs.setBool(_keyOnboardingSeen, value);

  bool get isOnboardingSeen => _prefs.getBool(_keyOnboardingSeen) ?? false;

  // ─── Language ───────────────────────────────────────────────────────────────
  Future<void> saveLanguage(String languageCode) async =>
      _prefs.setString(_keyLanguage, languageCode);

  String get language => _prefs.getString(_keyLanguage) ?? 'en';

  // ─── Theme ──────────────────────────────────────────────────────────────────
  Future<void> saveThemeMode(String mode) async =>
      _prefs.setString(_keyThemeMode, mode);

  String get themeMode => _prefs.getString(_keyThemeMode) ?? 'system';

  // ─── Location ───────────────────────────────────────────────────────────────
  static const String _keyLocationEnabled = 'location_enabled';
  static const String _keyManualLocationLat = 'manual_location_lat';
  static const String _keyManualLocationLon = 'manual_location_lon';
  static const String _keyManualLocationCity = 'manual_location_city';
  static const String _keyManualLocationCountry = 'manual_location_country';
  static const String _keyIsManualLocation = 'is_manual_location';

  Future<void> setLocationEnabled(bool value) async =>
      _prefs.setBool(_keyLocationEnabled, value);

  bool get isLocationEnabled => _prefs.getBool(_keyLocationEnabled) ?? true;

  // Manual Location Management
  Future<void> saveManualLocation({
    required double lat,
    required double lon,
    required String city,
    required String country,
  }) async {
    await _prefs.setDouble(_keyManualLocationLat, lat);
    await _prefs.setDouble(_keyManualLocationLon, lon);
    await _prefs.setString(_keyManualLocationCity, city);
    await _prefs.setString(_keyManualLocationCountry, country);
    await _prefs.setBool(_keyIsManualLocation, true);
  }

  Future<void> clearManualLocation() async {
    await _prefs.remove(_keyManualLocationLat);
    await _prefs.remove(_keyManualLocationLon);
    await _prefs.remove(_keyManualLocationCity);
    await _prefs.remove(_keyManualLocationCountry);
    await _prefs.setBool(_keyIsManualLocation, false);
  }

  bool get isManualLocation => _prefs.getBool(_keyIsManualLocation) ?? false;
  
  double? get manualLocationLat => _prefs.getDouble(_keyManualLocationLat);
  double? get manualLocationLon => _prefs.getDouble(_keyManualLocationLon);
  String? get manualLocationCity => _prefs.getString(_keyManualLocationCity);
  String? get manualLocationCountry => _prefs.getString(_keyManualLocationCountry);

  // ─── Remember Me ────────────────────────────────────────────────────────
  Future<void> saveRememberEmail(String email) async =>
      _prefs.setString(_keyRememberEmail, email);

  Future<void> clearRememberEmail() async =>
      _prefs.remove(_keyRememberEmail);

  String get rememberedEmail => _prefs.getString(_keyRememberEmail) ?? '';

  // ─── Chat Disclaimer (per-user) ─────────────────────────────────────────
  /// Builds a user-specific key so each user sees the disclaimer once.
  Future<String> _chatDisclaimerKey() async {
    final userId = await getUserId();
    return '${_keyChatDisclaimer}_${userId ?? 'anonymous'}';
  }

  Future<void> setChatDisclaimerSeen(bool value) async {
    final key = await _chatDisclaimerKey();
    await _prefs.setBool(key, value);
  }

  Future<bool> isChatDisclaimerSeenAsync() async {
    final key = await _chatDisclaimerKey();
    return _prefs.getBool(key) ?? false;
  }

  /// Sync getter — fallback for backward compatibility (uses generic key).
  bool get isChatDisclaimerSeen => _prefs.getBool(_keyChatDisclaimer) ?? false;

  // ─── Daily Chat Count (per-user, resets daily) ─────────────────────────────
  /// Builds a user-specific key for chat count
  Future<String> _chatCountKey() async {
    final userId = await getUserId();
    return '${_keyChatCount}_${userId ?? 'anonymous'}';
  }

  /// Builds a user-specific key for chat count date
  Future<String> _chatCountDateKey() async {
    final userId = await getUserId();
    return '${_keyChatCountDate}_${userId ?? 'anonymous'}';
  }

  /// Get today's date string (YYYY-MM-DD)
  String _getTodayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Get remaining chat messages for today
  Future<int> getDailyChatRemaining(int freeLimit) async {
    final countKey = await _chatCountKey();
    final dateKey = await _chatCountDateKey();
    
    final savedDate = _prefs.getString(dateKey);
    final today = _getTodayDateString();
    
    // If date changed, reset count
    if (savedDate != today) {
      await _prefs.setInt(countKey, 0);
      await _prefs.setString(dateKey, today);
      return freeLimit;
    }
    
    // Return remaining count
    final usedCount = _prefs.getInt(countKey) ?? 0;
    return (freeLimit - usedCount).clamp(0, freeLimit);
  }

  /// Increment daily chat count
  Future<void> incrementDailyChatCount() async {
    final countKey = await _chatCountKey();
    final dateKey = await _chatCountDateKey();
    final today = _getTodayDateString();
    
    final savedDate = _prefs.getString(dateKey);
    
    // If date changed, reset count
    if (savedDate != today) {
      await _prefs.setInt(countKey, 1);
      await _prefs.setString(dateKey, today);
    } else {
      final currentCount = _prefs.getInt(countKey) ?? 0;
      await _prefs.setInt(countKey, currentCount + 1);
    }
  }

  /// Reset daily chat count (for testing or manual reset)
  Future<void> resetDailyChatCount() async {
    final countKey = await _chatCountKey();
    final dateKey = await _chatCountDateKey();
    await _prefs.remove(countKey);
    await _prefs.remove(dateKey);
  }

  // ─── Chat History ───────────────────────────────────────────────────────────
  Future<void> saveChatHistory(String key, String jsonStr) async {
    await _prefs.setString(key, jsonStr);
  }

  String? getChatHistory(String key) {
    return _prefs.getString(key);
  }

  // ─── Clear All (Logout) ─────────────────────────────────────────────────────
  Future<void> clearAll() async {
    // Remove per-user chat disclaimer key before userId is wiped
    final disclaimerKey = await _chatDisclaimerKey();
    await _prefs.remove(disclaimerKey);
    // Also remove legacy generic key (if present)
    await _prefs.remove(_keyChatDisclaimer);

    // Do NOT remove per-user chat count keys on logout to prevent bypassing
    // the daily message limit by logging out and back in.
    // final chatCountKey = await _chatCountKey();
    // final chatCountDateKey = await _chatCountDateKey();
    // await _prefs.remove(chatCountKey);
    // await _prefs.remove(chatCountDateKey);

    // Clear all chat history keys from SharedPreferences
    final keys = _prefs.getKeys();
    final chatHistoryKeys = keys.where((key) => key.startsWith('chat_history_')).toList();
    for (final key in chatHistoryKeys) {
      await _prefs.remove(key);
    }

    await _secureStorage.deleteAll();
    await _prefs.remove(_keyIsLoggedIn);
    await _prefs.remove(_keyUserFullName);
    await _prefs.remove(_keyUserPicture);
    await _prefs.remove(_keyUserEmail);

    // Clear location cache
    await _prefs.remove(_keyManualLocationLat);
    await _prefs.remove(_keyManualLocationLon);
    await _prefs.remove(_keyManualLocationCity);
    await _prefs.remove(_keyManualLocationCountry);
    await _prefs.remove(_keyIsManualLocation);
  }
}
