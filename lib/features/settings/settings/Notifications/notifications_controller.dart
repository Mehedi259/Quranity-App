import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quranity/core/services/notification_service.dart';
import 'package:quranity/core/services/api_service.dart';
import 'package:quranity/core/network/api_constants.dart';

class NotificationsController extends GetxController {
  // Observable Toggle States
  final prayerTimesEnabled = true.obs;
  final dailyVerseEnabled = true.obs;
  final newVideoReleasesEnabled = true.obs;

  // Loading state for backend sync
  final isSyncing = false.obs;

  // SharedPreferences keys
  static const _kPrayerTimes = 'notif_prayer_times';
  static const _kDailyVerse = 'notif_daily_verse';
  static const _kNewVideoReleases = 'notif_new_video_releases';

  @override
  void onInit() {
    super.onInit();
    _loadNotificationSettings().then((_) => _syncGlobalNotificationState());
    // Fetch from backend after loading local settings
    fetchSettingsFromBackend();
  }

  /// Load saved notification settings from SharedPreferences
  Future<void> _loadNotificationSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      prayerTimesEnabled.value = prefs.getBool(_kPrayerTimes) ?? true;
      dailyVerseEnabled.value = prefs.getBool(_kDailyVerse) ?? true;
      newVideoReleasesEnabled.value = prefs.getBool(_kNewVideoReleases) ?? true;
      debugPrint('🔔 Notification settings loaded from SharedPreferences');
    } catch (e) {
      debugPrint('❌ Failed to load notification settings: $e');
    }
  }

  // ============================================================================
  // TOGGLE METHODS
  // ============================================================================

  /// Toggle Prayer Times Notifications
  void togglePrayerTimes(bool value) {
    prayerTimesEnabled.value = value;
    _saveSettings();
    _syncGlobalNotificationState();

    // Cancel or reschedule OS-level alarms immediately.
    try {
      final notifService = Get.find<NotificationService>();
      if (!value) {
        notifService.cancelAllPrayerNotifications();
      } else {
        // Restore alarms from cached prayer times so user doesn't have to
        // restart the app to get prayer notifications back.
        notifService.reschedulePrayerFromCache();
      }
    } catch (_) {}

    syncSettingsToBackend();
    debugPrint('🕌 Prayer Times: ${value ? "ON" : "OFF"}');
  }

  /// Toggle Daily Verse Notifications
  void toggleDailyVerse(bool value) {
    dailyVerseEnabled.value = value;
    _saveSettings();
    _syncGlobalNotificationState();
    syncSettingsToBackend();
    debugPrint('📖 Daily Verse: ${value ? "ON" : "OFF"}');
  }

  /// Toggle New Video Releases Notifications
  void toggleNewVideoReleases(bool value) {
    newVideoReleasesEnabled.value = value;
    _saveSettings();
    _syncGlobalNotificationState();
    // Sync to backend in background
    syncSettingsToBackend();
    debugPrint('🎥 New Video Releases: ${value ? "ON" : "OFF"}');
  }

  // ============================================================================
  // SAVE SETTINGS
  // ============================================================================
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPrayerTimes, prayerTimesEnabled.value);
      await prefs.setBool(_kDailyVerse, dailyVerseEnabled.value);
      await prefs.setBool(_kNewVideoReleases, newVideoReleasesEnabled.value);
      debugPrint('💾 Notification settings saved');
    } catch (e) {
      debugPrint('❌ Failed to save notification settings: $e');
    }
  }

  /// Sync with the global NotificationService.
  /// If ANY category is enabled, keep global notifications on.
  /// If ALL are disabled, turn off global notifications.
  void _syncGlobalNotificationState() {
    try {
      final notifService = Get.find<NotificationService>();
      final anyEnabled = prayerTimesEnabled.value ||
          dailyVerseEnabled.value ||
          newVideoReleasesEnabled.value;
      notifService.setNotificationsEnabled(anyEnabled);
    } catch (_) {
      // NotificationService may not be registered in some build flavours
    }
  }

  // ============================================================================
  // BACKEND API SYNC
  // ============================================================================

  /// Sync notification settings to backend API
  Future<void> syncSettingsToBackend() async {
    try {
      if (!Get.isRegistered<ApiService>()) {
        debugPrint('⚠️ [API-NOTIF] ApiService not registered, skipping backend sync');
        return;
      }

      isSyncing.value = true;
      final apiService = Get.find<ApiService>();
      
      final payload = {
        'prayer_times': prayerTimesEnabled.value,
        'daily_verse': dailyVerseEnabled.value,
        'new_video_releases': newVideoReleasesEnabled.value,
      };

      debugPrint('➡️ [API-NOTIF] POST Request to ${ApiConstants.notificationPreferences}');
      debugPrint('➡️ [API-NOTIF] Payload: $payload');

      final response = await apiService.post(
        ApiConstants.notificationPreferences,
        body: payload,
      );

      debugPrint('⬅️ [API-NOTIF] POST Response: $response');
      debugPrint('✅ [API-NOTIF] Settings synced to backend successfully.');
    } catch (e) {
      debugPrint('❌ [API-NOTIF] POST Backend sync failed: $e');
      // Don't block user - local settings still work
    } finally {
      isSyncing.value = false;
    }
  }

  /// Fetch notification settings from backend API
  Future<void> fetchSettingsFromBackend() async {
    try {
      if (!Get.isRegistered<ApiService>()) {
        debugPrint('⚠️ [API-NOTIF] ApiService not registered, using local settings');
        return;
      }

      final apiService = Get.find<ApiService>();
      
      debugPrint('➡️ [API-NOTIF] GET Request to ${ApiConstants.notificationPreferences}');
      
      final response = await apiService.get(
        ApiConstants.notificationPreferences,
      );
      
      debugPrint('⬅️ [API-NOTIF] GET Response: $response');

      if (response['data'] != null) {
        Map<String, dynamic> data = {};
        
        if (response['data'] is List) {
          final list = response['data'] as List;
          if (list.isNotEmpty && list.first is Map) {
            data = Map<String, dynamic>.from(list.first);
          }
        } else if (response['data'] is Map) {
          data = Map<String, dynamic>.from(response['data']);
        }

        if (data.isNotEmpty) {
          // Update from backend (backend is source of truth)
          prayerTimesEnabled.value = data['prayer_times'] ?? prayerTimesEnabled.value;
          dailyVerseEnabled.value = data['daily_verse'] ?? dailyVerseEnabled.value;
          newVideoReleasesEnabled.value = data['new_video_releases'] ?? newVideoReleasesEnabled.value;

          await _saveSettings();
          _syncGlobalNotificationState();

          // If backend disabled prayer times, cancel existing OS alarms.
          if (prayerTimesEnabled.value == false) {
            try {
              Get.find<NotificationService>().cancelAllPrayerNotifications();
            } catch (_) {}
          }

          debugPrint('✅ [API-NOTIF] Local settings updated with backend data: $data');
        } else {
          debugPrint('ℹ️ [API-NOTIF] Backend returned empty settings, keeping local defaults.');
        }
      }
    } catch (e) {
      debugPrint('⚠️ [API-NOTIF] GET Backend fetch failed, using local settings: $e');
      // Use local settings as fallback - no error shown to user
    }
  }

  // ============================================================================
  // HELPERS — used by other parts of the app to check preferences
  // ============================================================================

  bool get isPrayerTimesEnabled => prayerTimesEnabled.value;
  bool get isDailyVerseEnabled => dailyVerseEnabled.value;
  bool get isNewVideoReleasesEnabled => newVideoReleasesEnabled.value;
}