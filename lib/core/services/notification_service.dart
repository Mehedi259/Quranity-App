import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/widgets/customPrimaryButton.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/network/api_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TOP-LEVEL BACKGROUND HANDLERS
// Both must be top-level functions (NOT class methods or static methods)
// ─────────────────────────────────────────────────────────────────────────────

/// FCM background message handler — registered in main.dart.
/// Runs in a separate Dart isolate when the app is background/terminated.
/// For messages with a `notification` field, the OS shows them automatically.
/// For data-only messages we must show a local notification manually.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('📥 [NOTIF BG] messageId: ${message.messageId}');

  final data  = message.data;
  final event = data['event']?.toString() ?? '';
  final isVideoEvent = event == 'series_created' || event == 'series_part_added';

  // Messages with a notification field are shown automatically by the OS.
  // Still mark as seen so the polling sync won't show a duplicate when app resumes.
  if (message.notification != null) {
    if (isVideoEvent) {
      try {
        final prefs    = await SharedPreferences.getInstance();
        final seenIds  = Set<String>.from(prefs.getStringList('notif_seen_ids_v4') ?? []);
        final notifId  = data['notification_id']?.toString() ?? '';
        final seriesId = data['series_id']?.toString() ?? '';
        final videoName = data['name']?.toString() ?? '';
        final today    = DateTime.now().toIso8601String().substring(0, 10);
        // nameKey matches even when backend omits notification_id/series_id from FCM
        final nameKey  = '$event||$videoName||$today';
        if (notifId.isNotEmpty)  seenIds.add(notifId);
        if (seriesId.isNotEmpty) seenIds.add('series_${seriesId}_$today');
        if (videoName.isNotEmpty) seenIds.add(nameKey);
        await prefs.setStringList('notif_seen_ids_v4', seenIds.toList());
      } catch (_) {}
    }
    return;
  }

  if (data.isEmpty) return;

  // Try explicit title/body fields first, then generate from event type.
  String title = data['title']?.toString() ?? data['notification_title']?.toString() ?? '';
  String body  = data['body']?.toString()  ?? data['notification_body']?.toString()  ?? '';

  if (title.isEmpty || body.isEmpty) {
    final seriesName = data['series_name']?.toString() ?? '';
    final videoName  = data['name']?.toString()        ?? '';

    if (event == 'series_created') {
      title = title.isEmpty ? '🎥 New Video Series Released' : title;
      body  = body.isEmpty  ? (seriesName.isNotEmpty ? seriesName : 'A new video series is available') : body;
    } else if (event == 'series_part_added') {
      title = title.isEmpty ? '🎥 New Video Added' : title;
      body  = body.isEmpty
          ? (seriesName.isNotEmpty && videoName.isNotEmpty
          ? '$seriesName — $videoName'
          : seriesName.isNotEmpty
          ? seriesName
          : 'A new video has been added')
          : body;
    }
  }

  // Nothing to show if we still have no title or body
  if (title.isEmpty || body.isEmpty) return;

  // Re-initialize plugin in this background isolate (required by flutter_local_notifications)
  final plugin = FlutterLocalNotificationsPlugin();
  const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
  const iosSettings = DarwinInitializationSettings();
  await plugin.initialize(const InitializationSettings(android: androidSettings, iOS: iosSettings));

  const androidDetails = AndroidNotificationDetails(
    'quranity_general_channel',
    'General Notifications',
    channelDescription: 'Prayer times, new videos, and daily verses',
    importance: Importance.max,
    priority: Priority.high,
    icon: '@mipmap/launcher_icon',
  );
  const iosDetails = DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );

  await plugin.show(
    message.messageId.hashCode,
    title,
    body,
    const NotificationDetails(android: androidDetails, iOS: iosDetails),
  );

  // Mark as seen so polling sync won't show a duplicate when app next opens.
  if (isVideoEvent) {
    try {
      final prefs    = await SharedPreferences.getInstance();
      final seenIds  = Set<String>.from(prefs.getStringList('notif_seen_ids_v4') ?? []);
      final notifId   = data['notification_id']?.toString() ?? '';
      final seriesId  = data['series_id']?.toString() ?? '';
      final videoName = data['name']?.toString() ?? '';
      final today    = DateTime.now().toIso8601String().substring(0, 10);
      final nameKey  = '$event||$videoName||$today';
      if (notifId.isNotEmpty)   seenIds.add(notifId);
      if (seriesId.isNotEmpty)  seenIds.add('series_${seriesId}_$today');
      if (videoName.isNotEmpty) seenIds.add(nameKey);
      await prefs.setStringList('notif_seen_ids_v4', seenIds.toList());
    } catch (_) {}
  }
}

/// Local notification background tap handler — must be top-level
/// Called when user taps a local notification while app is terminated/background
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // App is not running — just log. Navigation happens when app opens.
  debugPrint('👆 [NOTIF LOCAL BG TAP] payload: ${response.payload}');
}

// ─────────────────────────────────────────────────────────────────────────────
// NOTIFICATION SERVICE
// ─────────────────────────────────────────────────────────────────────────────
class NotificationService extends GetxService {
  bool _initialized = false;

  // ── Public Observables ───────────────────────────────────────────────────
  final isNotificationsEnabled = true.obs;
  final notificationHistory = <Map<String, dynamic>>[].obs;
  final unreadNotifCount = 0.obs; // Reactive unread badge counter

  // ── Private ───────────────────────────────────────────────────────────────
  final _localNotifPlugin = FlutterLocalNotificationsPlugin();
  String? _cachedToken; // Used to avoid redundant sync calls
  bool _isSyncingVideoNotifs = false; // Mutex: prevents concurrent polling
  DateTime? _lastVideoNotifCheck;    // Debounce: prevents double-call within 30s

  // ── SharedPreferences Keys ────────────────────────────────────────────────
  static const _kPrayerTimes = 'notif_prayer_times';
  static const _kDailyVerse = 'notif_daily_verse';
  static const _kNewVideoReleases = 'notif_new_video_releases';
  static const _historyKey = 'notif_history_v4';
  static const _seenIdsKey = 'notif_seen_ids_v4';
  static const _kVerseNotifDate = 'notif_verse_shown_date';
  static const _maxHistory = 50;

  // Fixed notification ID for daily verse — OS replaces instead of stacking
  static const _kVerseNotifId = 1001;

  // ── Per-category toggle helpers ───────────────────────────────────────────
  Future<bool> get _prayerTimesEnabled async =>
      (await SharedPreferences.getInstance()).getBool(_kPrayerTimes) ?? true;

  Future<bool> get _dailyVerseEnabled async =>
      (await SharedPreferences.getInstance()).getBool(_kDailyVerse) ?? true;

  Future<bool> get _newVideoReleasesEnabled async =>
      (await SharedPreferences.getInstance()).getBool(_kNewVideoReleases) ??
          true;

  // ── Prayer meta ───────────────────────────────────────────────────────────
  static const _prayerIcons = {
    'fajr': '🌙',
    'dhuhr': '☀️',
    'asr': '🌤️',
    'maghrib': '🌅',
    'isha': '🌙',
  };
  static const _prayerArabic = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  // ═══════════════════════════════════════════════════════════════════════════
  // INIT
  // ═══════════════════════════════════════════════════════════════════════════
  Future<NotificationService> init() async {
    if (_initialized) return this;
    _initialized = true;

    await _initLocalNotifications();

    // FCM init runs in background — don't block app startup
    // (iOS FCM operations can hang waiting for APNs token)
    Future.delayed(const Duration(seconds: 1), () async {
      try {
        await _initFCM();
      } catch (e) {
        debugPrint('⚠️ [NOTIF] Background FCM init failed: $e');
      }
    });

    await _loadHistory();

    // Auto-update unread count whenever notificationHistory changes
    ever(notificationHistory, (_) => _refreshUnreadCount());
    _refreshUnreadCount();

    debugPrint('✅ [NOTIF] NotificationService ready');
    return this;
  }

  /// Recalculate unread count from notificationHistory
  void _refreshUnreadCount() {
    unreadNotifCount.value =
        notificationHistory.where((e) => e['read'] != true).length;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LOCAL NOTIFICATIONS SETUP
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _initLocalNotifications() async {
    // Timezone must be initialized before any zonedSchedule calls.
    // Without a correct timezone, scheduled alarms can fire at wrong times
    // or never fire at all (silent failure inside the plugin).
    tz_data.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      debugPrint('✅ [NOTIF] Timezone: ${tzInfo.identifier}');
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Failed to set local timezone: $e — falling back to UTC');
    }

    const androidSettings =
    AndroidInitializationSettings('@mipmap/launcher_icon');
    // Don't request permission here — will be requested from Home screen
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotifTapped,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    // Pre-create the Android notification channel so importance + sound +
    // vibration are guaranteed correct, regardless of per-notification details.
    // Without this, the OS sometimes creates the channel with default (low)
    // importance from the first notification, which means scheduled alarms
    // would arrive silently or never appear in the status bar.
    if (Platform.isAndroid) {
      await _createAndroidChannel();
    }

    debugPrint('✅ [NOTIF] Local notifications initialized');
  }

  /// Creates the Android notification channel with HIGH importance.
  /// Must be called once at app init. Calling again is idempotent (no-op).
  Future<void> _createAndroidChannel() async {
    try {
      const channel = AndroidNotificationChannel(
        'quranity_general_channel',
        'General Notifications',
        description: 'Prayer times, new videos, and daily verses',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );
      await _localNotifPlugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
      debugPrint('✅ [NOTIF] Android channel created with MAX importance');
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Channel creation error: $e');
    }
  }

  /// Called when user taps a LOCAL notification (shown in foreground).
  void _onLocalNotifTapped(NotificationResponse response) {
    final payload = response.payload ?? '';
    debugPrint('👆 [NOTIF] Local tap: $payload');
    _navigateFromPayload(payload);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // FCM SETUP (listeners only — no permission request)
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _initFCM() async {
    try {
      if (Firebase.apps.isEmpty) {
        debugPrint(
            '⚠️ [NOTIF] Skipping FCM setup because Firebase is not initialized.');
        return;
      }

      final messaging = FirebaseMessaging.instance;

      // 1. iOS foreground presentation options
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 2. FOREGROUND messages — show as in-app system notification
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);

      // 3. BACKGROUND/TERMINATED → App opened via notification tap
      FirebaseMessaging.onMessageOpenedApp.listen(_onBackgroundMessageTapped);

      // 4. App launched from TERMINATED via notification
      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        // Slight delay so app routes are ready
        await Future.delayed(const Duration(milliseconds: 500));
        _onBackgroundMessageTapped(initialMsg);
      }

      // 5. Token lifecycle: refresh listener
      messaging.onTokenRefresh.listen((newToken) {
        debugPrint('🔄 [NOTIF] Token refreshed, syncing...');
        _cachedToken = null; // force re-sync
        syncFCMTokenWithBackend();
      });

      debugPrint('✅ [NOTIF] FCM handlers registered');
    } catch (e) {
      debugPrint('⚠️ [NOTIF] FCM init error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // REQUEST PERMISSIONS (called from Home screen on first visit)
  // ─────────────────────────────────────────────────────────────────────────
  bool _permissionsRequested = false;

  /// Request notification permissions and sync FCM token.
  /// FCM permission is handled by PermissionFlowService; this method
  /// handles token sync and is kept for call sites that need it directly.
  Future<void> requestPermissions() async {
    if (_permissionsRequested) return;
    _permissionsRequested = true;

    try {
      if (Firebase.apps.isEmpty) return;

      final messaging = FirebaseMessaging.instance;

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        announcement: false,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('⚠️ [NOTIF] User denied notification permission');
        return;
      }

      debugPrint('✅ [NOTIF] Notification permission granted');

      // iOS: explicitly request local notification permission for scheduled
      // prayer alarms (flutter_local_notifications needs this separately).
      if (Platform.isIOS) {
        try {
          await _localNotifPlugin
              .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, badge: true, sound: true);
        } catch (_) {}
      }

      // Sync FCM token after permission granted
      Future.delayed(
          const Duration(seconds: 2), () => syncFCMTokenWithBackend());
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Permission request error: $e');
    }
  }

  /// Android 12+: requests exact alarm permission + shows battery optimization dialog.
  /// Called from PermissionFlowService after FCM permission is granted.
  Future<void> requestAndroidSpecificPermissions() async {
    if (!Platform.isAndroid) return;
    await _requestExactAlarmPermission();
    await _requestBatteryOptimizationExemption();
  }

  /// Android 12+: asks user to grant exact alarm permission via Settings.
  Future<void> _requestExactAlarmPermission() async {
    try {
      final androidImpl = _localNotifPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl == null) return;
      final canExact = await androidImpl.canScheduleExactNotifications();
      if (canExact == true) {
        debugPrint('✅ [NOTIF] Exact alarm permission already granted');
        return;
      }
      debugPrint('⚠️ [NOTIF] Exact alarm permission NOT granted — requesting...');
      await androidImpl.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Exact alarm permission request error: $e');
    }
  }

  /// Shows a one-time dialog guiding user to disable battery optimization.
  /// Samsung/Xiaomi/Oppo kill background alarms unless the app is exempted.
  Future<void> _requestBatteryOptimizationExemption() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const batteryDialogShownKey = 'battery_dialog_shown';
      if (prefs.getBool(batteryDialogShownKey) == true) return;
      await prefs.setBool(batteryDialogShownKey, true);

      await Future.delayed(const Duration(seconds: 20));

      Get.dialog(
        Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF2A2520),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.primaryGold.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: EdgeInsets.all(20.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header with Icon
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          color: AppColors.primaryGold,
                          size: 23.sp,
                        ),
                        SizedBox(width: 10.w),
                        Text(
                          'enable_prayer_alarms'.tr,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGold,
                            fontFamily: 'SF Pro',
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    // Body Text
                    Text(
                      'enable_prayer_alarms_desc'.tr,
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textWhite.withValues(alpha: 0.8),
                        fontFamily: 'SF Pro',
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 24.h),
                    // Open Settings Button
                    CustomPrimaryButton(
                      text: 'open_settings'.tr,
                      isFilled: true,
                      fontWeight: FontWeight.w700,
                      height: 50.h,
                      onPressed: () {
                        Get.back();
                        _openAppSettings();
                      },
                      filledBackgroundColor: AppColors.primaryGold,
                      filledTextColor: AppColors.black,
                    ),
                    SizedBox(height: 10.h),
                    // Later Button
                    CustomPrimaryButton(
                      text: 'later'.tr,
                      isFilled: false,
                      fontWeight: FontWeight.w500,
                      height: 44.h,
                      fontSize: 14,
                      onPressed: () => Get.back(),
                      outlinedBorderColor: AppColors.primaryGold.withValues(alpha: 0.3),
                      outlinedTextColor: AppColors.textWhite.withValues(alpha: 0.6),
                      outlinedBackgroundColor: Colors.transparent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        barrierDismissible: false,
      );
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Battery optimization dialog error: $e');
    }
  }

  void _openAppSettings() {
    try {
      // Uses Android Intent to open this app's system settings page
      const platform = MethodChannel('quranity/app_settings');
      platform.invokeMethod('openAppSettings');
    } catch (_) {
      // Fallback: silently skip if method channel not available
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MESSAGE HANDLERS
  // ─────────────────────────────────────────────────────────────────────────

  /// Called when FCM message arrives while app is IN FOREGROUND.
  Future<void> _onForegroundMessage(RemoteMessage message) async {
    debugPrint('📩 [NOTIF FG] ${message.notification?.title}');

    final notif = message.notification;
    final data  = message.data;
    final type  = data['type']?.toString()  ?? '';
    final event = data['event']?.toString() ?? '';

    // Verse: update home screen cache so HomeController won't re-fetch or
    // fire a duplicate local notification.
    if (type == 'verse' || event == 'daily_verse') {
      await _cacheVerseFromFCM(notif: notif, data: data);
    }

    // Video: mark as seen so polling sync won't show a duplicate on next resume.
    if (event == 'series_created' || event == 'series_part_added') {
      await _markVideoFCMNotifSeen(data);
    }

    // Save to in-app history
    await _saveToHistory(_buildHistoryEntry(
      messageId: message.messageId,
      notif: notif,
      data: data,
    ));

    // Show as system notification (since FCM won't show it on Android foreground)
    // On iOS, FCM shows it automatically because of setForegroundNotificationPresentationOptions
    if (notif != null && !GetPlatform.isIOS) {
      await showSystemNotification(
        title: notif.title ?? 'New Message',
        body: notif.body ?? '',
        payload: _buildPayload(data),
      );
    }
  }

  /// Updates SharedPreferences verse cache from an incoming FCM verse message.
  /// This prevents HomeController from re-fetching the verse and prevents a
  /// duplicate local notification from firing when the app next opens.
  Future<void> _cacheVerseFromFCM({
    RemoteNotification? notif,
    Map<String, dynamic> data = const {},
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().substring(0, 10);

      // Mark verse notification as shown today — showDailyVerseNotification
      // checks this key and skips if already set.
      await prefs.setString(_kVerseNotifDate, today);

      // Translation: prefer data payload, fall back to notification body
      final translation = data['translation']?.toString().isNotEmpty == true
          ? data['translation'].toString()
          : notif?.body ?? '';

      // Arabic text: only available if backend includes it in data payload
      final arabicText = data['arabic_text']?.toString() ?? '';

      // Surah info: prefer explicit data field, then parse from title
      String surahInfo = data['surah_info']?.toString() ?? '';
      if (surahInfo.isEmpty && notif?.title != null) {
        const prefix = '📖 Daily Verse • ';
        final title = notif!.title!;
        surahInfo = title.startsWith(prefix)
            ? title.substring(prefix.length).toUpperCase()
            : title;
      }

      // Mark verse as cached for today so HomeController Layer 2 hits the cache
      // and skips the fetchDailyVerse() call.
      await prefs.setString('home_verse_cache_date', today);

      if (translation.isNotEmpty) {
        await prefs.setString('home_verse_translation', translation);
      }
      if (surahInfo.isNotEmpty) {
        await prefs.setString('home_surah_info', surahInfo);
      }
      if (arabicText.isNotEmpty) {
        await prefs.setString('home_arabic_verse', arabicText);
      }

      debugPrint('📖 [NOTIF] Verse cache updated from FCM');
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Failed to cache verse from FCM: $e');
    }
  }

  /// Marks a video FCM notification as seen in SharedPreferences so that
  /// [syncVideoNotificationsFromBackend] won't show a duplicate push when the
  /// app next opens or resumes — regardless of which path delivered the FCM.
  ///
  /// Uses two keys for maximum coverage:
  ///   1. `notification_id` from FCM data  → matches backend DB id exactly
  ///   2. `series_{seriesId}_{date}`        → fallback when backend doesn't
  ///      include notification_id in the push payload
  Future<void> _markVideoFCMNotifSeen(Map<String, dynamic> data) async {
    try {
      final notifId   = data['notification_id']?.toString() ?? '';
      final seriesId  = data['series_id']?.toString()       ?? '';
      final videoName = data['name']?.toString()            ?? '';
      final event     = data['event']?.toString()           ?? '';
      if (notifId.isEmpty && seriesId.isEmpty && videoName.isEmpty) return;

      final prefs   = await SharedPreferences.getInstance();
      final seenIds = Set<String>.from(prefs.getStringList(_seenIdsKey) ?? []);
      final today   = DateTime.now().toIso8601String().substring(0, 10);
      final nameKey = '$event||$videoName||$today';

      if (notifId.isNotEmpty)   seenIds.add(notifId);
      if (seriesId.isNotEmpty)  seenIds.add('series_${seriesId}_$today');
      if (videoName.isNotEmpty) seenIds.add(nameKey);

      await prefs.setStringList(_seenIdsKey, seenIds.toList());
      debugPrint('🔕 [NOTIF] Video marked seen — notifId=$notifId seriesId=$seriesId name=$videoName');
    } catch (e) {
      debugPrint('⚠️ [NOTIF] _markVideoFCMNotifSeen error: $e');
    }
  }

  /// Called when user TAPS a background / terminated notification.
  Future<void> _onBackgroundMessageTapped(RemoteMessage message) async {
    debugPrint('👆 [NOTIF BG TAP] ${message.data}');

    final data  = message.data;
    final type  = data['type']?.toString()  ?? '';
    final event = data['event']?.toString() ?? '';

    // Verse: update home cache so HomeController won't re-fetch on open.
    if (type == 'verse' || event == 'daily_verse') {
      await _cacheVerseFromFCM(notif: message.notification, data: data);
    }

    // Video: mark as seen so polling sync won't show a duplicate after tap.
    if (event == 'series_created' || event == 'series_part_added') {
      await _markVideoFCMNotifSeen(data);
    }

    final payload = _buildPayload(data);
    _navigateFromPayload(payload);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DEEP LINK NAVIGATION
  // ─────────────────────────────────────────────────────────────────────────

  /// Builds a simple payload string from FCM data map.
  String _buildPayload(Map<String, dynamic> data) {
    if (data.isEmpty) return 'home';
    final type  = data['type']?.toString()  ?? '';
    final event = data['event']?.toString() ?? '';
    if (type == 'verse' || event == 'daily_verse') return 'daily_verse';
    return 'home';
  }

  /// Navigates user to the correct screen based on the notification payload.
  /// All notifications open the home screen — no deep link into specific content.
  void _navigateFromPayload(String payload) {
    Get.toNamed('/IslamicPrayerTimesPage');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // TOKEN LIFECYCLE
  // ─────────────────────────────────────────────────────────────────────────

  /// Gets the current FCM token. Returns null if permission denied.
  Future<String?> getFCMToken() async {
    try {
      if (Firebase.apps.isEmpty) return null;

      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        // On iOS, ensure APNs token is available before calling getToken
        if (GetPlatform.isIOS) {
          String? apnsToken = await messaging.getAPNSToken();

          if (apnsToken == null) {
            debugPrint('⏳ [NOTIF] Waiting for APNs token...');
            // Retry loop: max 15 seconds (10 retries * 1.5s)
            for (int i = 0; i < 10; i++) {
              await Future.delayed(const Duration(milliseconds: 1500));
              apnsToken = await messaging.getAPNSToken();
              if (apnsToken != null) break;
            }
          }

          if (apnsToken == null) {
            debugPrint(
                '⚠️ [NOTIF] APNs token still null after wait. FCM token might fail.');
          } else {
            debugPrint('✅ [NOTIF] APNs token ready: $apnsToken');
          }
        }

        return await messaging.getToken();
      }
    } catch (e) {
      debugPrint('⚠️ [NOTIF] getFCMToken error: $e');
    }
    return null;
  }

  /// Syncs FCM token to backend. Skips if token hasn't changed.
  /// Call this on: app init (if logged in), after login, after token refresh.
  Future<void> syncFCMTokenWithBackend() async {
    String? token;
    try {
      token = await getFCMToken();
      if (token == null) {
        debugPrint('ℹ️ [NOTIF] No token — permission not granted');
        return;
      }

      // Avoid redundant API calls if token is unchanged
      if (token == _cachedToken) {
        debugPrint('ℹ️ [NOTIF] Token unchanged — skipping sync');
        return;
      }

      final apiService = Get.find<ApiService>();

      // Optional: Check if user is logged in before syncing
      final storage = Get.find<StorageService>();
      if (!storage.isLoggedIn) {
        debugPrint('ℹ️ [NOTIF] User not logged in — skipping token sync');
        return;
      }

      final payload = {
        'registration_token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
      };

      debugPrint('🔑 [FCM TOKEN] $token');
      debugPrint('➡️ [API-NOTIF] POST Request to ${ApiConstants.saveToken}');
      debugPrint('➡️ [API-NOTIF] Payload: $payload');

      final response =
      await apiService.post(ApiConstants.saveToken, body: payload);

      _cachedToken = token;
      debugPrint('⬅️ [API-NOTIF] POST Response: $response');
      debugPrint('✅ [API-NOTIF] Token synced with backend successfully');
    } catch (e) {
      // Handle duplicate token error gracefully (device already registered)
      if (e.toString().contains('already exists')) {
        debugPrint('ℹ️ [API-NOTIF] Token already registered (this is normal)');
        if (token != null) _cachedToken = token; // Cache it anyway
      } else {
        debugPrint('❌ [API-NOTIF] Token sync failed: $e');
      }
    }
  }

  /// Removes token from backend on logout.
  /// This prevents notifications being sent to a logged-out device.
  Future<void> deleteTokenFromBackend() async {
    try {
      final token = _cachedToken ?? await getFCMToken();
      if (token == null) return;

      final apiService = Get.find<ApiService>();
      final payload = {
        'token': token,
        'registration_token': token,
      };

      debugPrint('➡️ [API-NOTIF] POST Request to ${ApiConstants.deleteToken}');
      debugPrint('➡️ [API-NOTIF] Payload: $payload');

      final response =
      await apiService.post(ApiConstants.deleteToken, body: payload);

      debugPrint('⬅️ [API-NOTIF] POST Response: $response');

      // Also delete from Firebase to invalidate the token completely
      if (Firebase.apps.isNotEmpty) {
        await FirebaseMessaging.instance.deleteToken();
      }

      _cachedToken = null;
      debugPrint('✅ [API-NOTIF] Token deleted from backend successfully');
    } catch (e) {
      debugPrint('❌ [API-NOTIF] Token delete failed: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SHOW SYSTEM NOTIFICATION (LOCAL)
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> showSystemNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!isNotificationsEnabled.value) return;
    // Random ID for one-off notifications (video, etc.) — OS stacks are fine here
    final id = Random().nextInt(100000);
    await _showWithFixedId(id: id, title: title, body: body, payload: payload);
  }

  /// Shows a notification with a stable [id] so the OS replaces a previous
  /// notification of the same type instead of stacking duplicates.
  Future<void> _showWithFixedId({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!isNotificationsEnabled.value) return;

    final androidDetails = AndroidNotificationDetails(
      'quranity_general_channel',
      'General Notifications',
      channelDescription: 'Prayer times, new videos, and daily verses',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/launcher_icon',
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'Quranity',
      ),
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifPlugin.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PRAYER NOTIFICATIONS
  // ─────────────────────────────────────────────────────────────────────────
  /// Called by the in-app timer when a prayer time is reached.
  /// Only saves to notification history — the OS-level scheduled notification
  /// (from scheduleAllPrayerNotifications) handles the actual banner/sound,
  /// preventing double notifications when the app is in background.
  Future<void> showPrayerInAppNotification({
    required String prayerName,
    required String prayerTime,
  }) async {
    if (!isNotificationsEnabled.value) return;
    if (!await _prayerTimesEnabled) return;

    final icon = _prayerIcons[prayerName] ?? '🕌';
    final arabic = _prayerArabic[prayerName] ?? '';
    final title = 'prayer_name_title'
        .trParams({'prayer': prayerName.capitalizeFirst ?? ''});
    final body =
    'prayer_time_body'.trParams({'prayer': prayerName, 'time': prayerTime});

    await _saveToHistory({
      'id': 'prayer_${prayerName}_${DateTime.now().millisecondsSinceEpoch}',
      'type': 'prayer',
      'prayerName': prayerName,
      'prayerTime': prayerTime,
      'icon': icon,
      'arabic': arabic,
      'title': title,
      'body': body,
      'timestamp': DateTime.now().toIso8601String(),
      'read': false,
    });
    // No showSystemNotification here — scheduled notification already shows it.
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DAILY VERSE NOTIFICATIONS
  // ─────────────────────────────────────────────────────────────────────────
  // In-memory mutex: two near-simultaneous calls (eg. HomeController fetch +
  // FCM verse handler) can both pass the SharedPreferences guard before
  // either writes — a synchronous flag closes that window.
  bool _verseNotifInProgress = false;

  Future<void> showDailyVerseNotification({
    required String arabicText,
    required String translation,
    required String reference,
  }) async {
    if (!isNotificationsEnabled.value) return;
    if (!await _dailyVerseEnabled) return;
    if (_verseNotifInProgress) {
      debugPrint('📖 [NOTIF] Daily verse already in progress — skipping');
      return;
    }
    _verseNotifInProgress = true;
    try {
      // Once-per-day guard — prevents duplicates on pull-to-refresh or multi-boot
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      if (prefs.getString(_kVerseNotifDate) == today) {
        debugPrint('📖 [NOTIF] Daily verse already shown today — skipping');
        return;
      }
      await prefs.setString(_kVerseNotifDate, today);

      final title = '📖 Daily Verse • $reference';
      final body = translation.length > 120
          ? '${translation.substring(0, 117)}...'
          : translation;

      final historyId = 'verse_$today';
      await _saveToHistory({
        'id': historyId,
        'type': 'verse',
        'title': title,
        'body': body,
        'icon': '📖',
        'timestamp': DateTime.now().toIso8601String(),
        'read': false,
      });

      await _showWithFixedId(
        id: _kVerseNotifId,
        title: title,
        body: body,
        payload: 'daily_verse',
      );
      debugPrint('📖 [NOTIF] Daily verse sent');
    } finally {
      _verseNotifInProgress = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // VIDEO NOTIFICATIONS (pull from backend)
  // ─────────────────────────────────────────────────────────────────────────

  /// Fetches unseen video notifications from backend and shows them.
  /// Call this when app comes to foreground (e.g., in HomeController).
  Future<void> checkAndShowNewVideoNotifications(ApiService apiService) async {
    if (!isNotificationsEnabled.value) return;
    if (!await _newVideoReleasesEnabled) return;

    // Debounce: _boot() and didChangeAppLifecycleState.resumed both fire on
    // app start. The mutex only blocks truly-concurrent calls; the debounce
    // blocks the sequential second call that arrives after the first finishes.
    final now = DateTime.now();
    if (_lastVideoNotifCheck != null &&
        now.difference(_lastVideoNotifCheck!).inSeconds < 30) {
      debugPrint('⏭️ [NOTIF] Video sync debounced (last check was ${now.difference(_lastVideoNotifCheck!).inSeconds}s ago)');
      return;
    }

    if (_isSyncingVideoNotifs) {
      debugPrint('⏭️ [NOTIF] Video sync already in progress — skipping');
      return;
    }
    _isSyncingVideoNotifs = true;
    _lastVideoNotifCheck  = now;
    try {
      await syncVideoNotificationsFromBackend(
        apiService,
        showUnseenPush: true,
      );
    } finally {
      _isSyncingVideoNotifs = false;
    }
  }

  /// Syncs full backend notification list into local history so the notification
  /// screen can always show all items (not only newly arrived ones).
  Future<void> syncVideoNotificationsFromBackend(
      ApiService apiService, {
        bool showUnseenPush = false,
      }) async {
    try {
      // Check if user is logged in before making API call
      final storage = Get.find<StorageService>();
      final token = await storage.getAccessToken();

      if (token == null || token.isEmpty) {
        debugPrint(
            'ℹ️ [NOTIF] Skipping video notification sync - user not logged in');
        return;
      }

      final prefs   = await SharedPreferences.getInstance();
      final seenIds = Set<String>.from(prefs.getStringList(_seenIdsKey) ?? []);
      final today   = DateTime.now().toIso8601String().substring(0, 10);

      // Purge date-based keys older than 14 days to keep seenIds small.
      // Only removes keys that contain a parseable date (nameKey and series_ keys).
      final cutoff = DateTime.now().subtract(const Duration(days: 14));
      seenIds.removeWhere((key) {
        // nameKey format: "event||name||2026-05-24"
        final parts = key.split('||');
        if (parts.length == 3) {
          final d = DateTime.tryParse(parts[2]);
          return d != null && d.isBefore(cutoff);
        }
        // series_ key format: "series_42_2026-05-24"
        if (key.startsWith('series_')) {
          final idx = key.lastIndexOf('_');
          if (idx > 0) {
            final d = DateTime.tryParse(key.substring(idx + 1));
            return d != null && d.isBefore(cutoff);
          }
        }
        return false;
      });

      final dynamic raw = await apiService.get(ApiConstants.videoNotifications);
      final List<dynamic> rawList = _unwrapList(raw);

      final fetchedVideoEntries = <Map<String, dynamic>>[];
      var shownCount = 0;

      for (final item in rawList) {
        if (item is! Map) continue;
        final n = Map<String, dynamic>.from(item);

        final mapped = _mapVideoNotificationToHistory(n);
        if (mapped == null) continue;

        fetchedVideoEntries.add(mapped);

        if (!showUnseenPush) continue;

        final id           = mapped['id']?.toString()         ?? '';
        final seriesId     = mapped['seriesId']?.toString()   ?? '';
        final videoName    = mapped['videoName']?.toString()  ?? '';
        final eventType    = mapped['event']?.toString()      ?? '';
        final syntheticKey = seriesId.isNotEmpty ? 'series_${seriesId}_$today' : '';
        // nameKey matches the key saved by firebaseMessagingBackgroundHandler
        // even when backend omits notification_id/series_id from FCM payload
        final nameKey      = (eventType.isNotEmpty && videoName.isNotEmpty)
            ? '$eventType||$videoName||$today'
            : '';

        // Skip if already shown: by backend ID, synthetic FCM key, name key, or is_read.
        final backendIsRead = mapped['read'] == true;
        final alreadySeen   = (id.isNotEmpty           && seenIds.contains(id)) ||
            (syntheticKey.isNotEmpty   && seenIds.contains(syntheticKey)) ||
            (nameKey.isNotEmpty        && seenIds.contains(nameKey));

        if (alreadySeen || backendIsRead) {
          // Normalise: ensure all keys are in seenIds to speed up future checks
          if (id.isNotEmpty)           seenIds.add(id);
          if (syntheticKey.isNotEmpty) seenIds.add(syntheticKey);
          if (nameKey.isNotEmpty)      seenIds.add(nameKey);
          continue;
        }

        // iOS: trust APNs/FCM to deliver the banner. When the app is
        // killed, iOS displays FCM `notification` pushes directly via APNs,
        // but the background isolate handler does NOT fire reliably — so
        // seenIds never records that delivery. Re-showing here would
        // produce a duplicate banner when the user next opens the app.
        // Skip the local re-show; the item still lands in history below.
        if (Platform.isIOS) {
          if (id.isNotEmpty)           seenIds.add(id);
          if (syntheticKey.isNotEmpty) seenIds.add(syntheticKey);
          if (nameKey.isNotEmpty)      seenIds.add(nameKey);
          continue;
        }

        // Pre-mark as seen BEFORE showing — prevents a second call (from
        // didChangeAppLifecycleState.resumed firing after _boot) from reading
        // stale seenIds and showing the same notification a second time.
        if (id.isNotEmpty)           seenIds.add(id);
        if (syntheticKey.isNotEmpty) seenIds.add(syntheticKey);
        if (nameKey.isNotEmpty)      seenIds.add(nameKey);
        await prefs.setStringList(_seenIdsKey, seenIds.toList());

        await showSystemNotification(
          title: mapped['title']?.toString() ?? 'new_video_notif_title'.tr,
          body: mapped['body']?.toString() ?? 'new_video_notif_body'.tr,
          payload: 'home',
        );

        shownCount++;
        await Future.delayed(const Duration(milliseconds: 300));
      }

      await _mergeVideoHistoryAndPersist(fetchedVideoEntries);
      await prefs.setStringList(_seenIdsKey, seenIds.toList());

      debugPrint(
        '🎥 [NOTIF] Synced ${fetchedVideoEntries.length} video notification(s), shown: $shownCount',
      );
    } catch (e) {
      debugPrint('❌ [NOTIF] syncVideoNotificationsFromBackend: $e');
    }
  }

  Map<String, dynamic>? _mapVideoNotificationToHistory(Map<String, dynamic> n) {
    final data = n['data'] is Map ? n['data'] as Map : {};
    final event = data['event']?.toString() ?? '';

    if (event != 'series_created' && event != 'series_part_added') return null;

    final id = n['id']?.toString() ?? '';
    final title = n['title']?.toString() ?? 'new_video_notif_title'.tr;
    final body = n['body']?.toString() ?? 'new_video_notif_body'.tr;
    final isRead = n['is_read'] == true;
    final created =
        n['created_at']?.toString() ?? DateTime.now().toIso8601String();
    final seriesId = data['series_id']?.toString() ?? '';
    final seriesName = data['series_name']?.toString() ?? '';
    final videoName = data['name']?.toString() ?? '';

    return {
      'id': id,
      'type': 'video',
      'title': title,
      'body': body,
      'seriesId': seriesId,
      'seriesName': seriesName,
      'videoName': videoName,
      'event': event,
      'icon': '🎥',
      'timestamp': created,
      'read': isRead,
    };
  }

  Future<void> _mergeVideoHistoryAndPersist(
      List<Map<String, dynamic>> fetchedVideoEntries,
      ) async {
    final nonVideo = notificationHistory
        .where((entry) => entry['type'] != 'video')
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final existingVideo = notificationHistory
        .where((entry) => entry['type'] == 'video')
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    String getDedupKey(Map<String, dynamic> e) {
       final title = e['title']?.toString() ?? '';
       final body = e['body']?.toString() ?? '';
       final event = e['event']?.toString() ?? '';
       final videoName = e['videoName']?.toString() ?? '';
       final timestamp = e['timestamp']?.toString() ?? '';
       final date = timestamp.length >= 10 ? timestamp.substring(0, 10) : '';
       
       if (event.isNotEmpty && videoName.isNotEmpty) {
           return '$event||$videoName||$date';
       }
       return '$title||$body||$date';
    }

    final mergedVideoMap = <String, Map<String, dynamic>>{};
    
    // First, add all existing local video notifications
    for (final e in existingVideo) {
      mergedVideoMap[getDedupKey(e)] = e;
    }

    // Then, overwrite/add with the newly fetched ones from backend.
    // This perfectly deduplicates FCM pushes (which might have FCM messageId as 'id')
    // and backend fetches (which have DB id).
    for (final e in fetchedVideoEntries) {
      mergedVideoMap[getDedupKey(e)] = e;
    }

    final merged = <Map<String, dynamic>>[
      ...nonVideo,
      ...mergedVideoMap.values,
    ];

    merged.sort((a, b) =>
        _safeParseTs(b['timestamp']).compareTo(_safeParseTs(a['timestamp'])));

    if (merged.length > _maxHistory) {
      merged.removeRange(_maxHistory, merged.length);
    }

    notificationHistory.value = merged;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _historyKey,
      notificationHistory.map((e) => jsonEncode(e)).toList(),
    );
  }

  DateTime _safeParseTs(dynamic ts) {
    final raw = ts?.toString() ?? '';
    return DateTime.tryParse(raw) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  List<dynamic> _unwrapList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is List) return raw['data'] as List;
      if (raw['results'] is List) return raw['results'] as List;
      if (raw['data'] is Map) {
        final inner = raw['data'] as Map;
        if (inner['results'] is List) return inner['results'] as List;
      }
    }
    return [];
  }


  // ─────────────────────────────────────────────────────────────────────────
  // HISTORY HELPER: Build entry from FCM RemoteMessage fields
  // ─────────────────────────────────────────────────────────────────────────
  Map<String, dynamic> _buildHistoryEntry({
    String? messageId,
    RemoteNotification? notif,
    Map<String, dynamic> data = const {},
  }) {
    final event = data['event']?.toString() ?? '';
    final type = data['type']?.toString() ?? '';

    // Detect notification category from FCM data
    if (type == 'verse' || event == 'daily_verse') {
      return {
        'id': messageId ?? 'verse_${DateTime.now().toIso8601String().substring(0, 10)}',
        'type': 'verse',
        'title': notif?.title ?? '📖 Daily Verse',
        'body': notif?.body ?? '',
        'icon': '📖',
        'timestamp': DateTime.now().toIso8601String(),
        'read': false,
      };
    }

    final seriesId = data['series_id']?.toString() ?? '';
    final seriesName = data['series_name']?.toString() ?? '';
    final videoName = data['name']?.toString() ?? '';

    return {
      'id': messageId ?? DateTime.now().toIso8601String(),
      'type': 'video',
      'title': notif?.title ?? 'New Message',
      'body': notif?.body ?? '',
      'seriesId': seriesId,
      'seriesName': seriesName,
      'videoName': videoName,
      'event': event,
      'icon': '🎥',
      'timestamp': DateTime.now().toIso8601String(),
      'read': false,
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HISTORY PERSISTENCE
  // ─────────────────────────────────────────────────────────────────────────

  /// Validates notification data before adding to history
  bool _isValidNotification(Map<String, dynamic> item) {
    // Must have a type
    if (item['type'] == null) {
      debugPrint('⚠️ [NOTIF] Invalid: missing type');
      return false;
    }

    // Must have a non-empty title
    final title = item['title']?.toString().trim();
    if (title == null || title.isEmpty) {
      debugPrint('⚠️ [NOTIF] Invalid: missing or empty title');
      return false;
    }

    // Must have an ID for deduplication
    if (item['id'] == null) {
      debugPrint('⚠️ [NOTIF] Invalid: missing id');
      return false;
    }

    return true;
  }

  Future<void> _saveToHistory(Map<String, dynamic> entry) async {
    try {
      // Validate before adding
      if (!_isValidNotification(entry)) {
        debugPrint('❌ [NOTIF] Skipping invalid notification: $entry');
        return;
      }

      // Remove duplicate if exists
      notificationHistory.removeWhere((e) => e['id'] == entry['id']);

      // Add to beginning
      notificationHistory.insert(0, entry);

      // Enforce history limit
      if (notificationHistory.length > _maxHistory) {
        notificationHistory.removeRange(
            _maxHistory, notificationHistory.length);
        debugPrint('📊 [NOTIF] History trimmed to $_maxHistory items');
      }

      // Trigger Obx/ever listeners
      notificationHistory.refresh();

      // Persist to storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          _historyKey, notificationHistory.map((e) => jsonEncode(e)).toList());
    } catch (e) {
      debugPrint('❌ [NOTIF] _saveToHistory error: $e');
    }
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_historyKey) ?? [];
      
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final loadedList = list.map((e) => Map<String, dynamic>.from(jsonDecode(e))).toList();
      
      // Auto-clear old prayer notifications (keep only today's)
      loadedList.removeWhere((item) {
        if (item['type'] == 'prayer') {
          final ts = item['timestamp'] as String?;
          if (ts != null && ts.length >= 10) {
            final date = ts.substring(0, 10);
            if (date != todayStr) return true; // remove if not from today
          }
        }
        return false;
      });

      notificationHistory.value = loadedList;
      
      // Save back to storage if we removed anything
      if (loadedList.length < list.length) {
        await prefs.setStringList(_historyKey, loadedList.map((e) => jsonEncode(e)).toList());
      }
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PUBLIC HISTORY CONTROLS
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> clearHistory() async {
    notificationHistory.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
    await prefs.remove(_seenIdsKey);
    
    // Track clear action so Home Controller doesn't re-sync today's prayer notifications
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setString('cleared_prayer_date', todayStr);
  }

  Future<void> markAllRead() async {
    for (final e in notificationHistory) {
      e['read'] = true;
    }
    notificationHistory.refresh();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _historyKey, notificationHistory.map((e) => jsonEncode(e)).toList());
  }

  Future<void> markAllVideoNotificationsReadRemote() async {
    // Mark local first for instant UI update (red dot disappears immediately)
    await markAllRead();

    // Then sync with backend in background
    try {
      final apiService = Get.find<ApiService>();
      final response =
      await apiService.get(ApiConstants.videoNotificationsReadAll);
      final success = _looksSuccessful(response);

      if (success) {
        debugPrint('✅ [NOTIF] Backend read-all synced successfully');
      } else {
        debugPrint('⚠️ [NOTIF] Backend read-all response unclear: $response');
      }
    } catch (e) {
      debugPrint('❌ [NOTIF] Backend sync failed (local still marked): $e');
      // Local notifications are already marked as read, so UX is not affected
    }
  }

  bool _looksSuccessful(Map<String, dynamic> response) {
    if (response.isEmpty) return true;
    if (response['success'] == true) return true;
    if (response['status'] == true) return true;
    final code = response['code'];
    if (code is int && code >= 200 && code < 300) return true;
    // Backend returns {"detail": "...", "updated_count": N} on read-all
    if (response['updated_count'] is int) return true;
    if (response['detail'] is String) return true;
    return false;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // GETTERS & SETTERS
  // ─────────────────────────────────────────────────────────────────────────
  int get unreadCount => unreadNotifCount.value;

  void setNotificationsEnabled(bool enabled) =>
      isNotificationsEnabled.value = enabled;

  bool get notificationsEnabled => isNotificationsEnabled.value;

  // ─────────────────────────────────────────────────────────────────────────
  // SCHEDULED PRAYER NOTIFICATIONS (fires even when app is off)
  // ─────────────────────────────────────────────────────────────────────────

  // Base notification ID for each prayer. Each prayer uses 7 consecutive IDs
  // (baseId + dayOffset) to cover the next 7 days.
  // Layout: Fajr=2000-2006, Dhuhr=2010-2016, Asr=2020-2026,
  //         Maghrib=2030-2036, Isha=2040-2046
  static const _prayerBaseIds = {
    'fajr':    2000,
    'dhuhr':   2010,
    'asr':     2020,
    'maghrib': 2030,
    'isha':    2040,
  };

  static const _scheduleDays = 7;

  /// Returns the most reliable scheduling mode that's actually permitted.
  ///
  /// `exactAllowWhileIdle` is the well-tested mode for prayer alarms:
  ///   - Exact firing time
  ///   - Fires during Doze mode
  ///   - Works reliably on Samsung/Xiaomi when permission is granted
  ///   - Doesn't trigger device-specific quirks that `alarmClock` mode does
  ///
  /// Falls back to `inexactAllowWhileIdle` if SCHEDULE_EXACT_ALARM is denied.
  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (!Platform.isAndroid) return AndroidScheduleMode.exactAllowWhileIdle;
    try {
      final canExact = await _localNotifPlugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.canScheduleExactNotifications();
      if (canExact == true) {
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
      debugPrint('⚠️ [NOTIF] Exact alarms NOT permitted — using inexact fallback');
      return AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (e) {
      debugPrint('⚠️ [NOTIF] _resolveAndroidScheduleMode error: $e');
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  /// Cancels all 35 scheduled prayer alarms (5 prayers × 7 days).
  /// Call this when the user disables prayer notifications.
  Future<void> cancelAllPrayerNotifications() async {
    for (final baseId in _prayerBaseIds.values) {
      for (int day = 0; day < _scheduleDays; day++) {
        await _localNotifPlugin.cancel(baseId + day);
      }
    }
    debugPrint('⏰ [NOTIF] All prayer notifications cancelled');
  }

  // ── Reactive health state (used by home banner + diagnostic panel) ────────
  final notificationHealthIssue = RxnString(); // null = healthy

  /// Updates [notificationHealthIssue] so the UI can react.
  /// Returns the issue string (or null if healthy).
  Future<String?> checkNotificationHealth() async {
    if (!Platform.isAndroid) {
      notificationHealthIssue.value = null;
      return null;
    }
    try {
      // 1. Notification permission via FCM
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        notificationHealthIssue.value = 'permission';
        return 'permission';
      }

      // 2. Exact alarm permission (Android 12+)
      final canExact = await _localNotifPlugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.canScheduleExactNotifications();
      if (canExact != true) {
        notificationHealthIssue.value = 'exactAlarm';
        return 'exactAlarm';
      }

      notificationHealthIssue.value = null;
      return null;
    } catch (e) {
      debugPrint('⚠️ [NOTIF] checkNotificationHealth error: $e');
      notificationHealthIssue.value = null;
      return null;
    }
  }

  /// Lightweight check: verifies that prayer alarms exist in the OS.
  /// Reschedules only if alarms are missing (e.g., permission revoked,
  /// force-stopped, cleared by OS). Safe to call on every app resume.
  Future<void> ensurePrayerAlarmsScheduled() async {
    if (!isNotificationsEnabled.value) return;
    if (!await _prayerTimesEnabled) return;
    try {
      // Detect Android exact-alarm permission grant (denied → granted).
      // On first launch, alarms are scheduled before the user grants this
      // permission, so they land in inexact mode and fire 5–15 min late.
      // When the permission flips to granted, force a reschedule so the
      // existing alarms get rewritten in exact mode.
      if (Platform.isAndroid) {
        const exactGrantedKey = 'notif_exact_alarm_granted';
        final canExact = await _localNotifPlugin
            .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications() ??
            false;
        final prefs = await SharedPreferences.getInstance();
        final wasGranted = prefs.getBool(exactGrantedKey) ?? false;
        if (canExact != wasGranted) {
          await prefs.setBool(exactGrantedKey, canExact);
          if (canExact && !wasGranted) {
            debugPrint(
                '🔄 [NOTIF] Exact alarm newly granted — rescheduling in exact mode');
            await reschedulePrayerFromCache();
            return;
          }
        }
      }

      final pending = await _localNotifPlugin.pendingNotificationRequests();
      final prayerAlarmIds = <int>{};
      for (final baseId in _prayerBaseIds.values) {
        for (int day = 0; day < _scheduleDays; day++) {
          prayerAlarmIds.add(baseId + day);
        }
      }
      final pendingPrayerCount =
          pending.where((p) => prayerAlarmIds.contains(p.id)).length;

      // If fewer than one full day's worth of alarms (5) are pending,
      // assume the schedule has drifted/been wiped and rebuild from cache.
      if (pendingPrayerCount < 5) {
        debugPrint(
            '⚠️ [NOTIF] Only $pendingPrayerCount prayer alarms pending — rescheduling');
        await reschedulePrayerFromCache();
      } else {
        debugPrint('✅ [NOTIF] $pendingPrayerCount prayer alarms healthy');
      }
    } catch (e) {
      debugPrint('⚠️ [NOTIF] ensurePrayerAlarmsScheduled error: $e');
    }
  }

  /// Re-schedules prayer notifications using the cached prayer times stored
  /// by HomeController. Call this when the user re-enables prayer notifications
  /// so alarms are restored immediately without waiting for the next app restart.
  Future<void> reschedulePrayerFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('home_prayer_times');
      if (raw == null || raw.isEmpty) {
        debugPrint('⚠️ [NOTIF] No cached prayer times — will reschedule on next fetch');
        return;
      }
      final list = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (list.isNotEmpty) {
        await scheduleAllPrayerNotifications(list);
        debugPrint('⏰ [NOTIF] Prayer notifications rescheduled from cache');
      }
    } catch (e) {
      debugPrint('⚠️ [NOTIF] reschedulePrayerFromCache error: $e');
    }
  }

  /// Cancels all previously scheduled prayer notifications then re-schedules
  /// each prayer for the next 7 days so notifications fire even if the user
  /// does not open the app daily.
  Future<void> scheduleAllPrayerNotifications(
      List<Map<String, dynamic>> prayerTimes) async {
    if (!isNotificationsEnabled.value) return;
    if (!await _prayerTimesEnabled) return;

    // Cancel all 35 slots (5 prayers × 7 days)
    for (final baseId in _prayerBaseIds.values) {
      for (int day = 0; day < _scheduleDays; day++) {
        await _localNotifPlugin.cancel(baseId + day);
      }
    }

    final now          = tz.TZDateTime.now(tz.local);
    final today        = tz.TZDateTime(tz.local, now.year, now.month, now.day);
    final scheduleMode = await _resolveAndroidScheduleMode();

    int scheduledCount = 0;

    for (final p in prayerTimes) {
      final name     = (p['name']?.toString() ?? '').toLowerCase();
      final fullTime = p['fullTime']?.toString() ?? '';
      final baseId   = _prayerBaseIds[name];
      if (baseId == null || fullTime.isEmpty) continue;

      final parts = fullTime.split(':');
      if (parts.length != 2) continue;
      final hour   = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) continue;

      final icon        = _prayerIcons[name]  ?? '🕌';
      final arabic      = _prayerArabic[name] ?? '';
      final displayName = name[0].toUpperCase() + name.substring(1);
      final title       = '$icon $displayName Prayer • $arabic';
      final body        = 'It\'s time for $displayName prayer (${p['time']} ${p['period']})';

      for (int day = 0; day < _scheduleDays; day++) {
        // Use Duration addition to correctly handle month/year rollovers
        final targetDay = today.add(Duration(days: day));
        final scheduled = tz.TZDateTime(
          tz.local,
          targetDay.year, targetDay.month, targetDay.day,
          hour, minute,
        );

        // Skip times already in the past
        if (scheduled.isBefore(now)) continue;

        try {
          await _localNotifPlugin.zonedSchedule(
            baseId + day,
            title,
            body,
            scheduled,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'quranity_general_channel',
                'General Notifications',
                channelDescription: 'Prayer times, new videos, and daily verses',
                importance: Importance.max,
                priority: Priority.high,
                icon: '@mipmap/launcher_icon',
                playSound: true,
                enableVibration: true,
              ),
              iOS: DarwinNotificationDetails(
                presentAlert: true,
                presentBadge: true,
                presentSound: true,
                interruptionLevel: InterruptionLevel.timeSensitive,
              ),
            ),
            androidScheduleMode: scheduleMode,
            uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
            payload: 'prayer_time',
          );
          scheduledCount++;
        } catch (e) {
          debugPrint('⚠️ [NOTIF] Failed to schedule $displayName Day+$day: $e');
        }
      }
    }

    debugPrint('⏰ [NOTIF] Scheduled $scheduledCount prayer alarms (mode: $scheduleMode)');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DEBUG HELPERS (remove before production release)
  // ─────────────────────────────────────────────────────────────────────────

  /// Shows an IMMEDIATE notification — verifies the basic notification path works
  /// (permission, channel, icon). If this fails, notifications won't work at all.
  Future<void> debugShowNotificationNow() async {
    await showSystemNotification(
      title: '🔔 Test Notification (Now)',
      body: 'If you see this, basic notifications work!',
      payload: 'test',
    );
    debugPrint('🔔 [TEST] Immediate notification shown');
  }

  /// Schedules a test notification N seconds from now.
  /// Returns a detailed diagnostic map so the UI can show what actually happened.
  ///
  /// Common silent failures it catches:
  ///   - Exact alarm permission missing (status: "EXACT_ALARM_DENIED")
  ///   - Timezone mis-configured (status: "TIMEZONE_ERROR")
  ///   - Plugin exception (status: "EXCEPTION")
  ///   - Alarm scheduled but not in pending list (status: "NOT_IN_PENDING")
  Future<Map<String, dynamic>> debugScheduleTestAlarm({
    int secondsFromNow = 60,
  }) async {
    final result = <String, dynamic>{};
    try {
      // Cancel any previous test alarm
      await _localNotifPlugin.cancel(9999);

      // Verify exact alarm permission upfront
      if (Platform.isAndroid) {
        final canExact = await _localNotifPlugin
            .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications();
        result['canScheduleExact'] = canExact == true;
        if (canExact != true) {
          result['warning'] =
          'Exact alarm permission DENIED — alarm will use inexact mode (may delay 5-15 min)';
        }
      }

      final scheduleMode = await _resolveAndroidScheduleMode();
      result['scheduleMode'] = scheduleMode.toString().split('.').last;

      final now    = tz.TZDateTime.now(tz.local);
      final fireAt = now.add(Duration(seconds: secondsFromNow));
      result['now']     = now.toString();
      result['fireAt']  = fireAt.toString();
      result['timezone'] = tz.local.name;

      await _localNotifPlugin.zonedSchedule(
        9999,
        '🕌 Test Scheduled Alarm',
        'Fired after ${secondsFromNow}s — scheduling works!',
        fireAt,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'quranity_general_channel',
            'General Notifications',
            channelDescription: 'Prayer times, new videos, and daily verses',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/launcher_icon',
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'prayer_time',
      );

      // Verify the alarm actually landed in the pending list
      final pending = await _localNotifPlugin.pendingNotificationRequests();
      final found = pending.any((p) => p.id == 9999);
      result['inPendingList'] = found;
      result['status'] = found ? 'SCHEDULED' : 'NOT_IN_PENDING';

      debugPrint('⏰ [TEST] Schedule result: $result');
      return result;
    } catch (e, st) {
      result['status'] = 'EXCEPTION';
      result['error'] = e.toString();
      debugPrint('❌ [TEST] Schedule failed: $e\n$st');
      return result;
    }
  }

  /// Returns a diagnostic snapshot of the notification system.
  /// Useful for figuring out why scheduled alarms aren't firing.
  Future<Map<String, dynamic>> debugDiagnostics() async {
    final result = <String, dynamic>{};

    // FCM permission status
    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      result['fcmPermission'] = settings.authorizationStatus.toString().split('.').last;
    } catch (e) {
      result['fcmPermission'] = 'ERROR: $e';
    }

    // Exact alarm permission (Android only)
    if (Platform.isAndroid) {
      try {
        final canExact = await _localNotifPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications();
        result['exactAlarmPermission'] = canExact == true ? 'GRANTED' : 'DENIED';
      } catch (e) {
        result['exactAlarmPermission'] = 'ERROR: $e';
      }
    } else {
      result['exactAlarmPermission'] = 'N/A (iOS)';
    }

    // Pending alarms breakdown
    try {
      final pending = await _localNotifPlugin.pendingNotificationRequests();
      result['totalPending'] = pending.length;

      final prayerAlarmIds = <int>{};
      for (final baseId in _prayerBaseIds.values) {
        for (int day = 0; day < _scheduleDays; day++) {
          prayerAlarmIds.add(baseId + day);
        }
      }
      result['prayerAlarmsPending'] = pending.where((p) => prayerAlarmIds.contains(p.id)).length;
      result['testAlarmPending'] = pending.any((p) => p.id == 9999);

      // Sample the next prayer alarm (lowest ID still pending)
      final prayerSorted = pending
          .where((p) => prayerAlarmIds.contains(p.id))
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      if (prayerSorted.isNotEmpty) {
        result['nextPrayerAlarmTitle'] = prayerSorted.first.title;
      }
    } catch (e) {
      result['pendingError'] = e.toString();
    }

    // Prayer cache present?
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('home_prayer_times');
      result['prayerCacheExists'] = raw != null && raw.isNotEmpty;
    } catch (_) {
      result['prayerCacheExists'] = false;
    }

    // Toggles
    result['prayerTimesToggle'] = await _prayerTimesEnabled;
    result['globalNotifEnabled'] = isNotificationsEnabled.value;

    debugPrint('🩺 [DIAGNOSTICS] $result');
    return result;
  }

  /// Cancels the test alarm if it's still pending (so tests don't accumulate).
  Future<void> debugCancelTestAlarm() async {
    await _localNotifPlugin.cancel(9999);
  }

  /// Triggers the Android exact-alarm permission flow (opens system settings).
  /// Public wrapper so the debug panel can invoke it.
  Future<bool> debugRequestExactAlarmPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final androidImpl = _localNotifPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl == null) return false;
      final canExact = await androidImpl.canScheduleExactNotifications();
      if (canExact == true) return true;
      final granted = await androidImpl.requestExactAlarmsPermission();
      return granted == true;
    } catch (e) {
      debugPrint('⚠️ [NOTIF] debugRequestExactAlarmPermission error: $e');
      return false;
    }
  }

  /// Opens this app's system settings page (for battery optimization fix).
  Future<void> debugOpenAppSettings() async {
    try {
      const platform = MethodChannel('quranity/app_settings');
      await platform.invokeMethod('openAppSettings');
    } catch (e) {
      debugPrint('⚠️ [NOTIF] debugOpenAppSettings error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DAILY VERSE REMINDER (fires at 7 AM even when app is off)
  // ─────────────────────────────────────────────────────────────────────────

  static const _kVerseReminderId = 1002;

  /// Schedules (or re-schedules) a repeating daily notification at 07:00.
  /// The notification fires even when the app is terminated.
  /// Call once after app install and again whenever the schedule may have
  /// been cleared (e.g., after app update).
  Future<void> scheduleDailyVerseReminder() async {
    if (!isNotificationsEnabled.value) return;
    if (!await _dailyVerseEnabled) return;

    // Cancel previous repeating reminder before re-scheduling
    await _localNotifPlugin.cancel(_kVerseReminderId);

    final now = tz.TZDateTime.now(tz.local);
    var next7am = tz.TZDateTime(tz.local, now.year, now.month, now.day, 7, 0);
    if (next7am.isBefore(now)) {
      next7am = next7am.add(const Duration(days: 1));
    }

    try {
      await _localNotifPlugin.zonedSchedule(
        _kVerseReminderId,
        '📖 Daily Verse',
        'Your daily Quranic verse is ready — open Quranity',
        next7am,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'quranity_general_channel',
            'General Notifications',
            channelDescription: 'Prayer times, new videos, and daily verses',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/launcher_icon',
            playSound: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: false,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // repeats daily
        payload: 'daily_verse',
      );
      debugPrint('📖 [NOTIF] Daily verse reminder scheduled at 07:00 daily');
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Failed to schedule daily verse reminder: $e');
    }
  }
}