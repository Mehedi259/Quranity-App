import 'dart:async';
import 'dart:convert';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/api_service.dart';
import '../../core/network/api_constants.dart';
import '../../core/services/notification_service.dart';
import 'menu_drawer_Screen/Menu_Drawer_Screen.dart';
import 'menu_drawer_Screen/menu_controller.dart';
import 'notifications/notification_screen.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/permission_flow_service.dart';

class HomeController extends GetxController with WidgetsBindingObserver {
  final _apiService          = Get.find<ApiService>();
  final _notificationService = Get.find<NotificationService>();

  // ── Cache keys ────────────────────────────────────────────────────────────
  static const _kCacheDate        = 'home_cache_date';
  static const _kPrayerTimes      = 'home_prayer_times';
  static const _kMakruhTimes      = 'home_makruh_times';
  static const _kNafalPrayers     = 'home_nafal_prayers';
  static const _kSunrise          = 'home_sunrise';
  static const _kSunset           = 'home_sunset';
  static const _kAsrMethod        = 'home_asr_method';
  static const _kCity             = 'home_city';
  static const _kCountry          = 'home_country';
  static const _kTimezone         = 'home_timezone';
  static const _kArabicVerse      = 'home_arabic_verse';
  static const _kVerseTranslation = 'home_verse_translation';
  static const _kSurahInfo        = 'home_surah_info';
  static const _kVerseCacheDate   = 'home_verse_cache_date';

  /// In-memory flag: true once data is successfully loaded this session.
  bool _dataLoaded = false;

  // State
  final isLoading            = true.obs;
  final hasError             = false.obs;
  final errorMessage         = ''.obs;
  final isDailyVerseLoading  = false.obs;

  // ── Search ────────────────────────────────────────────────────────────────
  final searchQuery    = ''.obs;
  final isSearchActive = false.obs;
  final searchFocusNode = FocusNode();
  final searchTextController = TextEditingController();

  /// Section keys used for search matching.
  /// Each key maps to translation keys the user might type to find that section.
  static const List<Map<String, dynamic>> _searchableSections = [
    {
      'id': 'time_cards',
      'keywords': ['sunrise', 'sunset', 'mecca', 'local', 'time', 'clock', 'সূর্যোদয়', 'সূর্যাস্ত'],
    },
    {
      'id': 'prayer_label',
      'keywords': ['prayer_times', 'prayer', 'salah', 'salat', 'নামাজ', 'নামাযের সময়'],
    },
    {
      'id': 'next_prayer',
      'keywords': ['next_prayer', 'next prayer', 'upcoming', 'countdown', 'fajr', 'dhuhr', 'asr', 'maghrib', 'isha', 'পরবর্তী নামাজ'],
    },
    {
      'id': 'prayer_grid',
      'keywords': ['prayer_times', 'prayer grid', 'all prayers', 'fajr', 'dhuhr', 'asr', 'maghrib', 'isha', 'salah times'],
    },
    {
      'id': 'daily_verse',
      'keywords': ['daily_verse', 'daily verse', 'verse', 'quran', 'ayah', 'surah', 'آية', 'আয়াত'],
    },
    {
      'id': 'makruh_nafal',
      'keywords': ['makruh', 'nafal', 'makruh_times', 'nafal_prayers', 'ishraq', 'chasht', 'tahajjud', 'zawal', 'মাকরুহ', 'নফল'],
    },
  ];

  bool isSectionVisible(String sectionId) {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return true;

    try {
      final section = _searchableSections.firstWhere(
        (s) => s['id'] == sectionId,
        orElse: () => <String, dynamic>{},
      );
      if (section.isEmpty) return true;

      final keywords = (section['keywords'] as List<String>?) ?? [];
      // Check if query matches any keyword
      for (final keyword in keywords) {
        if (keyword.toLowerCase().contains(query)) return true;
        // Also check localized translation
        final translated = keyword.tr.toLowerCase();
        if (translated.contains(query)) return true;
      }
      return false;
    } catch (_) {
      return true; // Show section on error — safe fallback
    }
  }

  /// Whether any section matches the current search query.
  bool get hasSearchResults {
    if (searchQuery.value.trim().isEmpty) return true;
    for (final section in _searchableSections) {
      if (isSectionVisible(section['id'] as String)) return true;
    }
    return false;
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchTextController.clear();
    searchQuery.value = '';
    isSearchActive.value = false;
    searchFocusNode.unfocus();
  }

  void activateSearch() {
    isSearchActive.value = true;
    // Small delay to ensure the TextField is built before focusing
    Future.delayed(const Duration(milliseconds: 100), () {
      searchFocusNode.requestFocus();
    });
  }

  // Location
  final isLocationEnabled = true.obs;
  final isManualLocation = false.obs; // Track if using manual location
  final currentCity    = 'Dhaka'.obs;
  final currentCountry = 'Bangladesh'.obs;
  final locationTimezone = ''.obs;
  final latitude       = 23.8103.obs;
  final longitude      = 90.4125.obs;

  // Time
  final localTime    = ''.obs;
  final localPeriod  = ''.obs;
  final meccaTime    = ''.obs;
  final meccaPeriod  = ''.obs;
  final sunriseTime  = ''.obs;
  final sunsetTime   = ''.obs;

  // Daily Verse
  final arabicVerse      = 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ'.obs;
  final verseTranslation = '"All praise is due to Allah,\nLord of all the worlds."'.obs;
  final surahInfo        = 'SURAH AL-FATIHA \u2022 AYAH 1'.obs;

  // Next Prayer
  final nextPrayerName      = 'fajr'.obs;
  final nextPrayerTime      = ''.obs;
  final nextPrayerCountdown = '0h 0m'.obs;
  final activePrayer        = ''.obs;

  // Prayer Times
  final prayerTimes  = <Map<String, dynamic>>[].obs;
  final makruhTimes  = <Map<String, String>>[].obs;
  final nafalPrayers = <Map<String, String>>[].obs;
  final asrMethod    = 'Standard'.obs;

  // Duplicate-notification guard
  final _shownNotifKeys = <String>{};

  Timer? _timer;

  // ─── Navigation ───────────────────────────────────────────────────────────
  int get unreadNotificationCount => _notificationService.unreadNotifCount.value;
  bool get hasUnreadNotifications => _notificationService.unreadNotifCount.value > 0;

  Future<void> openNotifications() async {
    // Navigate to notification screen - screen will handle marking as read
    Get.to(() => const NotificationScreen());
  }

  void openMenuDrawer() {
    if (Get.isRegistered<MenuDrawerController>()) {
      Get.find<MenuDrawerController>().refreshProfile();
    }
    Get.to(() => const MenuDrawerScreen(),
        transition: Transition.leftToRight,
        duration: const Duration(milliseconds: 300));
  }

  // ─── Lifecycle ────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  @override
  void onReady() {
    super.onReady();
    _runPermissionFlow();
    // Sync FCM token — runs after login so the "not logged in" guard passes.
    // onTokenRefresh fires before login on first install and gets skipped,
    // so we re-try here to guarantee the backend has a valid push token.
    Future.delayed(const Duration(seconds: 4), () {
      _notificationService.syncFCMTokenWithBackend();
      _notificationService.checkNotificationHealth();
    });
  }

  Future<void> _runPermissionFlow() async {
    try {
      // Let the home screen fully settle after login before showing anything
      await Future.delayed(const Duration(milliseconds: 3500));
      await Get.find<PermissionFlowService>().runPermissionFlow();
    } catch (e) {
      debugPrint('⚠️ [HOME] Permission flow error: $e');
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    searchTextController.dispose();
    searchFocusNode.dispose();
    super.onClose();
  }

  /// Called automatically when app goes to foreground from background.
  /// We use this to silently check for new video notifications.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('🔄 [HOME] App resumed — checking notifications & prayer times');
      // Silently refresh notifications in background
      _notificationService.checkAndShowNewVideoNotifications(_apiService);
      // Ensure prayer alarms are still pending in OS; reschedule if wiped.
      _notificationService.ensurePrayerAlarmsScheduled();
      // Sync any prayer notifications we missed while app was killed
      _syncMissedPrayerNotifs();
      // Re-evaluate notification permission health (user may have toggled
      // settings while the app was backgrounded).
      _notificationService.checkNotificationHealth();
      // Refresh prayer times if the day has changed
      final today = _todayKey();
      SharedPreferences.getInstance().then((prefs) {
        final cached = prefs.getString(_kCacheDate);
        if (cached != today) {
          debugPrint('📅 [HOME] New day detected — refreshing prayer times');
          _boot(forceRefresh: true);
        } else if (!isManualLocation.value) {
          _checkIfLocationChanged();
        }
      });
    }
  }

  Future<void> _checkIfLocationChanged() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      var permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) return;

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 5),
      );

      final distance = Geolocator.distanceBetween(latitude.value, longitude.value, pos.latitude, pos.longitude);
      if (distance > 5000) { // 5km
        debugPrint('🔄 [HOME] Location changed significantly (>5km) — refreshing prayer times');
        _boot(forceRefresh: true);
      }
    } catch (_) {}
  }

  // ─── Boot (3-layer cache) ─────────────────────────────────────────────────
  Future<void> _boot({bool forceRefresh = false}) async {
    // Layer 1 — In-memory: already loaded this session, just ensure timer runs
    if (_dataLoaded && !forceRefresh) {
      if (_timer == null) _startTimer();
      isLoading.value = false;
      return;
    }

    try {
      isLoading.value = true;
      hasError.value  = false;

      final prefs  = await SharedPreferences.getInstance();
      final today  = _todayKey();
      final cached = prefs.getString(_kCacheDate);

      // Layer 2 — SharedPreferences: cached today's data
      if (!forceRefresh && cached == today) {
        await _restoreFromCache(prefs);
        _startTimer();
        isLoading.value = false;
        _dataLoaded     = true;

        // Verify prayer alarms are still pending in OS; reschedule if missing.
        // Cache hit skips the API path that normally schedules them.
        _notificationService.ensurePrayerAlarmsScheduled();
        _syncMissedPrayerNotifs();

        // Background-refresh verse if it's stale
        final verseCached = prefs.getString(_kVerseCacheDate);
        if (verseCached != today) fetchDailyVerse();

        // Also check notifications silently (may have missed while app was closed)
        _notificationService.checkAndShowNewVideoNotifications(_apiService);
        return;
      }

      // Layer 3 — Fresh API fetch (parallel loading for better performance)
      await _getCurrentLocation();
      
      // Fetch prayer times and daily verse in parallel
      await Future.wait([
        fetchPrayerTimes(),
        fetchDailyVerse(),
      ]);
      
      await _saveToCache(prefs, today);
      _startTimer();
      _syncMissedPrayerNotifs();

      _notificationService.checkAndShowNewVideoNotifications(_apiService);

      _dataLoaded     = true;
      isLoading.value = false;
    } catch (e) {
      // Fallback: show stale cache instead of error screen
      try {
        final prefs  = await SharedPreferences.getInstance();
        final cached = prefs.getString(_kCacheDate);
        if (cached != null) {
          await _restoreFromCache(prefs);
          _startTimer();
          _dataLoaded     = true;
          isLoading.value = false;
          return;
        }
      } catch (_) {}

      hasError.value     = true;
      errorMessage.value = e.toString();
      isLoading.value    = false;
    }
  }

  // ── Permission request (runs once per session) ──────────────────────────
  // ─── Cache helpers ────────────────────────────────────────────────────────
  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2,'0')}-${n.day.toString().padLeft(2,'0')}';
  }

  Future<void> _saveToCache(SharedPreferences prefs, String today) async {
    await prefs.setString(_kCacheDate,    today);
    await prefs.setString(_kCity,         currentCity.value);
    await prefs.setString(_kCountry,      currentCountry.value);
    await prefs.setString(_kTimezone,     locationTimezone.value);
    await prefs.setString(_kSunrise,      sunriseTime.value);
    await prefs.setString(_kSunset,       sunsetTime.value);
    await prefs.setString(_kAsrMethod,    asrMethod.value);
    await prefs.setString(_kPrayerTimes,  jsonEncode(prayerTimes.toList()));
    await prefs.setString(_kMakruhTimes,  jsonEncode(makruhTimes.toList()));
    await prefs.setString(_kNafalPrayers, jsonEncode(nafalPrayers.toList()));
  }

  Future<void> _saveDailyVerseCache(SharedPreferences prefs, String today) async {
    await prefs.setString(_kVerseCacheDate,   today);
    await prefs.setString(_kArabicVerse,      arabicVerse.value);
    await prefs.setString(_kVerseTranslation, verseTranslation.value);
    await prefs.setString(_kSurahInfo,        surahInfo.value);
  }

  Future<void> _restoreFromCache(SharedPreferences prefs) async {
    isLocationEnabled.value = Get.find<StorageService>().isLocationEnabled;
    currentCity.value      = prefs.getString(_kCity)             ?? currentCity.value;
    currentCountry.value   = prefs.getString(_kCountry)          ?? currentCountry.value;
    locationTimezone.value = prefs.getString(_kTimezone)         ?? '';
    sunriseTime.value      = prefs.getString(_kSunrise)          ?? '';
    sunsetTime.value       = prefs.getString(_kSunset)           ?? '';
    asrMethod.value        = prefs.getString(_kAsrMethod)        ?? 'Standard';
    arabicVerse.value      = prefs.getString(_kArabicVerse)      ?? arabicVerse.value;
    verseTranslation.value = prefs.getString(_kVerseTranslation) ?? verseTranslation.value;
    surahInfo.value        = prefs.getString(_kSurahInfo)        ?? surahInfo.value;

    final ptRaw = prefs.getString(_kPrayerTimes);
    if (ptRaw != null) {
      prayerTimes.value = (jsonDecode(ptRaw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }

    final mkRaw = prefs.getString(_kMakruhTimes);
    if (mkRaw != null) {
      makruhTimes.value = (jsonDecode(mkRaw) as List)
          .map((e) => Map<String, String>.from(
                (e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
          .toList();
    }

    final nfRaw = prefs.getString(_kNafalPrayers);
    if (nfRaw != null) {
      nafalPrayers.value = (jsonDecode(nfRaw) as List)
          .map((e) => Map<String, String>.from(
                (e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
          .toList();
    }

    _calculateNextPrayer();
  }

  // ─── Location ─────────────────────────────────────────────────────────────
  Future<void> _getCurrentLocation() async {
    try {
      final storage = Get.find<StorageService>();
      final enabled = storage.isLocationEnabled;
      isLocationEnabled.value = enabled;
      
      if (!enabled) {
        debugPrint('⚠️ [HOME] Location disabled in app settings, using default');
        _setDefaultLocation();
        return;
      }

      // ✅ Check if user has set manual location
      if (storage.isManualLocation) {
        final lat = storage.manualLocationLat;
        final lon = storage.manualLocationLon;
        final city = storage.manualLocationCity;
        final country = storage.manualLocationCountry;

        if (lat != null && lon != null && city != null && country != null) {
          latitude.value = lat;
          longitude.value = lon;
          currentCity.value = city;
          currentCountry.value = country;
          isManualLocation.value = true;
          debugPrint('✅ [HOME] Using manual location: $city, $country');
          return;
        }
      }

      // GPS location
      isManualLocation.value = false;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.deniedForever || 
          permission == LocationPermission.denied) {
        // Use default location if permission denied
        debugPrint('⚠️ [HOME] Location permission denied, using default');
        _setDefaultLocation();
        return;
      }
      
      // Add timeout to prevent hanging
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );
      
      latitude.value  = pos.latitude;
      longitude.value = pos.longitude;

      // Fetch city/country with timeout
      final marks = await placemarkFromCoordinates(
        pos.latitude, 
        pos.longitude
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () => [],
      );
      
      if (marks.isNotEmpty) {
        currentCity.value    = marks[0].locality ?? 'Unknown';
        currentCountry.value = marks[0].country  ?? 'Unknown';
      }
      debugPrint('✅ [HOME] Using GPS location: ${currentCity.value}, ${currentCountry.value}');
    } catch (e) {
      debugPrint('⚠️ [HOME] Location error: $e, using default');
      _setDefaultLocation();
    }
  }

  void _setDefaultLocation() {
    currentCity.value    = 'Dhaka';
    currentCountry.value = 'Bangladesh';
    latitude.value       = 23.8103;
    longitude.value      = 90.4125;
    isManualLocation.value = false;
  }

  /// Set manual location from map picker
  /// This will override GPS location and persist across app restarts
  Future<void> setManualLocation(
    double lat,
    double lon,
    String city,
    String country,
  ) async {
    try {
      final storage = Get.find<StorageService>();
      
      // Save to persistent storage
      await storage.saveManualLocation(
        lat: lat,
        lon: lon,
        city: city,
        country: country,
      );

      // Update reactive state
      latitude.value = lat;
      longitude.value = lon;
      currentCity.value = city;
      currentCountry.value = country;
      isManualLocation.value = true;

      debugPrint('✅ [HOME] Manual location set: $city, $country ($lat, $lon)');

      // Refresh all location-based data
      await _refreshAllLocationData();
    } catch (e) {
      debugPrint('❌ [HOME] Failed to set manual location: $e');
      rethrow;
    }
  }

  /// Clear manual location and switch back to GPS
  Future<void> clearManualLocation() async {
    try {
      final storage = Get.find<StorageService>();
      await storage.clearManualLocation();
      
      isManualLocation.value = false;
      debugPrint('✅ [HOME] Manual location cleared, switching to GPS');

      // Refresh location from GPS
      await _getCurrentLocation();
      await _refreshAllLocationData();
    } catch (e) {
      debugPrint('❌ [HOME] Failed to clear manual location: $e');
      rethrow;
    }
  }

  /// Refresh all location-dependent data
  Future<void> _refreshAllLocationData() async {
    try {
      // Clear cache to force fresh data
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kCacheDate);

      // Fetch fresh prayer times for new location
      await fetchPrayerTimes();

      // Recalculate next prayer
      _calculateNextPrayer();

      // Update clock
      _updateClock();

      debugPrint('✅ [HOME] All location-based data refreshed');
    } catch (e) {
      debugPrint('❌ [HOME] Failed to refresh location data: $e');
    }
  }

  Future<void> refreshLocationBasedData() async {
    await _getCurrentLocation();
    await fetchPrayerTimes();
  }

  // ─── Prayer Times API ─────────────────────────────────────────────────────
  Future<void> fetchPrayerTimes() async {
    try {
      final response = await _apiService.get(
        ApiConstants.prayerTimeByLatLon,
        queryParameters: {'lat': latitude.value, 'lon': longitude.value},
      ).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw 'Prayer times request timeout',
      );

      if (response['code'] == 200 && response['data'] != null) {
        final data    = response['data'] as Map<String, dynamic>;
        final timings = data['timings'] as Map<String, dynamic>?;
        
        if (timings == null || timings.isEmpty) {
          throw 'Invalid timings data';
        }

        final meta = data['meta'];
        if (meta != null) {
          asrMethod.value =
          (meta['school']?.toString() ?? '') == 'HANAFI' ? 'Hanafi' : 'Standard';
          locationTimezone.value = meta['timezone']?.toString() ?? '';
        }

        _parsePrayerTimes(timings);
        _calculateNextPrayer();
        await _notificationService.scheduleAllPrayerNotifications(prayerTimes);
      } else {
        throw 'Invalid prayer times response: ${response['code']}';
      }
    } catch (e) {
      debugPrint('❌ [HOME] Prayer times error: $e');
      throw 'Failed to load prayer times: $e';
    }
  }

  void _parsePrayerTimes(Map<String, dynamic> t) {
    // Validate and parse prayer times
    final fajr    = _fmt(t['Fajr'] ?? '05:00');
    final dhuhr   = _fmt(t['Dhuhr'] ?? '12:00');
    final asr     = _fmt(t['Asr'] ?? '15:30');
    final maghrib = _fmt(t['Maghrib'] ?? '18:00');
    final isha    = _fmt(t['Isha'] ?? '19:30');
    final sunrise = _fmt(t['Sunrise'] ?? '06:00');
    final sunset  = _fmt(t['Sunset'] ?? '18:00');

    // Ensure sunrise/sunset are properly set
    sunriseTime.value = sunrise['12h'] ?? '6:00 AM';
    sunsetTime.value  = sunset['12h'] ?? '6:00 PM';

    prayerTimes.value = [
      {'name': 'fajr',    'time': fajr['time'],    'period': fajr['period'],    'fullTime': fajr['24h']},
      {'name': 'dhuhr',   'time': dhuhr['time'],   'period': dhuhr['period'],   'fullTime': dhuhr['24h']},
      {'name': 'asr',     'time': asr['time'],     'period': asr['period'],     'fullTime': asr['24h']},
      {'name': 'maghrib', 'time': maghrib['time'], 'period': maghrib['period'], 'fullTime': maghrib['24h']},
      {'name': 'isha',    'time': isha['time'],    'period': isha['period'],    'fullTime': isha['24h']},
    ];

    _calcMakruh(sunrise, sunset, dhuhr);
    _calcNafal(sunrise);
  }

  Map<String, String> _fmt(String t24) {
    try {
      // Remove any timezone info or extra characters (e.g., "05:30 (PKT)")
      final cleaned = t24.split(' ')[0].trim();
      final p  = cleaned.split(':');
      
      if (p.length < 2) {
        return {'24h': '00:00', 'time': '12:00', 'period': 'AM', '12h': '12:00 AM'};
      }
      
      var h    = int.parse(p[0]);
      final m  = p[1];
      final ap = h >= 12 ? 'PM' : 'AM';
      if (h > 12) h -= 12;
      if (h == 0) h = 12;
      return {'24h': cleaned, 'time': '$h:$m', 'period': ap, '12h': '$h:$m $ap'};
    } catch (e) {
      debugPrint('⚠️ [HOME] Time format error: $t24 - $e');
      return {'24h': '00:00', 'time': '12:00', 'period': 'AM', '12h': '12:00 AM'};
    }
  }

  void _calcMakruh(Map<String, String> sr, Map<String, String> ss,
      Map<String, String> dh) {
    try {
      final srTime = sr['12h'] ?? '6:00 AM';
      final sr24 = sr['24h'] ?? '06:00';
      final dhTime = dh['12h'] ?? '12:00 PM';
      final dh24 = dh['24h'] ?? '12:00';
      final ss24 = ss['24h'] ?? '18:00';
      
      // 1. After Sunrise: From sunrise until sun rises a spear's length (~15-20 min)
      final afterSunrise = _addMin(sr24, 20) ?? '6:20 AM';
      
      // 2. Zawal (Midday): ~10-15 minutes before Dhuhr when sun is at zenith
      final beforeZawal = _subMin(dh24, 10) ?? '11:50 AM';
      
      // 3. Before Sunset: From when sun starts to yellow until it sets (~15-20 min)
      final beforeSunset = _subMin(ss24, 20) ?? '5:40 PM';
      final afterSunset = _addMin(ss24, 5) ?? '6:05 PM';
      
      makruhTimes.value = [
        {'label': 'sunrise_label', 'time': '$srTime - $afterSunrise'},
        {'label': 'zawal_label',   'time': '$beforeZawal - $dhTime'},
        {'label': 'sunset_label',  'time': '$beforeSunset - $afterSunset'},
      ];
    } catch (e) {
      debugPrint('⚠️ [HOME] Makruh calculation error: $e');
      makruhTimes.value = [];
    }
  }

  void _calcNafal(Map<String, String> sr) {
    try {
      final srTime = sr['24h'] ?? '06:00';
      
      // Ishraq: 15 minutes after sunrise (location-based)
      final ishraqTime = _addMin(srTime, 15) ?? '6:15 AM';
      
      // Chasht (Duha): 3 hours after sunrise (location-based)
      // Best time is when sun is high (mid-morning)
      final chashtTime = _addMin(srTime, 180) ?? '9:00 AM';
      
      // Tahajjud: Calculate last third of night (location-based)
      // Last third starts approximately 2 hours before Fajr
      final tahajjudTime = _calculateTahajjudTime();
      
      nafalPrayers.value = [
        {'label': 'ishraq_label',   'time': ishraqTime},
        {'label': 'chasht_label',   'time': chashtTime},
        {'label': 'tahajjud_label', 'time': tahajjudTime},
      ];
    } catch (e) {
      debugPrint('⚠️ [HOME] Nafal calculation error: $e');
      nafalPrayers.value = [];
    }
  }
  
  /// Calculate Tahajjud time (last third of night, ~2 hours before Fajr)
  String _calculateTahajjudTime() {
    try {
      if (prayerTimes.isEmpty) return '3:00 AM';
      
      // Get Fajr time (first prayer)
      final fajrTime = prayerTimes[0]['fullTime']?.toString() ?? '05:00';
      
      // Tahajjud best time: 1.5-2 hours before Fajr
      final tahajjud = _subMin(fajrTime, 120); // 2 hours before Fajr
      
      return tahajjud ?? '3:00 AM';
    } catch (e) {
      debugPrint('⚠️ [HOME] Tahajjud calculation error: $e');
      return '3:00 AM';
    }
  }

  String? _addMin(String t24, int min) {
    try {
      final p = t24.split(':');
      if (p.length < 2) return null;
      
      var h = int.parse(p[0]);
      var m = int.parse(p[1]) + min;
      if (m >= 60) { h += m ~/ 60; m %= 60; }
      if (h >= 24) h -= 24;
      return _fmt('${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}')['12h'];
    } catch (e) {
      debugPrint('⚠️ [HOME] Add minutes error: $e');
      return null;
    }
  }

  String? _subMin(String t24, int min) {
    try {
      final p = t24.split(':');
      if (p.length < 2) return null;
      
      var h = int.parse(p[0]);
      var m = int.parse(p[1]) - min;
      if (m < 0) { h--; m += 60; }
      if (h < 0) h += 24;
      return _fmt('${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}')['12h'];
    } catch (e) {
      debugPrint('⚠️ [HOME] Subtract minutes error: $e');
      return null;
    }
  }

  DateTime _getNowInTargetTimezone() {
    final tzName = locationTimezone.value;
    if (tzName.isNotEmpty) {
      try {
        final location = tz.getLocation(tzName);
        final nowTz = tz.TZDateTime.now(location);
        return DateTime(nowTz.year, nowTz.month, nowTz.day, nowTz.hour, nowTz.minute, nowTz.second);
      } catch (e) {
        // Fallback to local device time
      }
    }
    return DateTime.now();
  }

  void _calculateNextPrayer() {
    if (prayerTimes.isEmpty) return;
    
    try {
      final now = _getNowInTargetTimezone();
      final cur = '${now.hour.toString().padLeft(2,'0')}:${now.minute.toString().padLeft(2,'0')}';

      for (int i = 0; i < prayerTimes.length; i++) {
        final p = prayerTimes[i];
        final fullTime = p['fullTime']?.toString();
        if (fullTime == null) continue;
        
        if (_cmpTime(cur, fullTime) < 0) {
          nextPrayerName.value = p['name']?.toString() ?? 'fajr';
          nextPrayerTime.value = '${p['time']} ${p['period']}';
          
          if (i == 0) {
            activePrayer.value = prayerTimes.last['name']?.toString() ?? 'isha';
          } else {
            activePrayer.value = prayerTimes[i - 1]['name']?.toString() ?? 'fajr';
          }
          
          _calcCountdown(fullTime);
          return;
        }
      }
      
      // If all prayers passed, next is Fajr tomorrow
      if (prayerTimes.isNotEmpty) {
        final firstPrayer = prayerTimes[0];
        nextPrayerName.value = 'fajr';
        nextPrayerTime.value = '${firstPrayer['time']} ${firstPrayer['period']}';
        activePrayer.value   = prayerTimes.last['name']?.toString() ?? 'isha';
        _calcCountdown(firstPrayer['fullTime']?.toString() ?? '05:00');
      }
    } catch (e) {
      debugPrint('⚠️ [HOME] Next prayer calculation error: $e');
    }
  }

  int _cmpTime(String a, String b) {
    final ap = a.split(':'); final bp = b.split(':');
    final ah = int.parse(ap[0]); final bh = int.parse(bp[0]);
    final am = int.parse(ap[1]); final bm = int.parse(bp[1]);
    return ah != bh ? ah.compareTo(bh) : am.compareTo(bm);
  }

  void _calcCountdown(String target) {
    try {
      final now = _getNowInTargetTimezone();
      final p   = target.split(':');
      
      if (p.length < 2) {
        nextPrayerCountdown.value = '0h 0m 0s';
        return;
      }
      
      var t = DateTime(now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
      if (t.isBefore(now)) t = t.add(const Duration(days: 1));
      
      final d = t.difference(now);
      final hours = d.inHours;
      final minutes = d.inMinutes % 60;
      final seconds = d.inSeconds % 60;
      
      // Always show seconds for real-time countdown
      if (hours > 0) {
        nextPrayerCountdown.value = '${hours}h ${minutes}m ${seconds}s';
      } else if (minutes > 0) {
        nextPrayerCountdown.value = '${minutes}m ${seconds}s';
      } else {
        nextPrayerCountdown.value = '${seconds}s';
      }
    } catch (e) {
      debugPrint('⚠️ [HOME] Countdown calculation error: $e');
      nextPrayerCountdown.value = '0h 0m 0s';
    }
  }

  // ─── Timer (1 second for real-time countdown) ─────────────────────────────
  String _lastTimerDate = '';

  void _startTimer() {
    if (_timer != null) return; // already running — don't duplicate
    _updateClock();
    _calculateNextPrayer();
    _lastTimerDate = _todayKey();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _calculateNextPrayer();

      final now = DateTime.now();

      // Every minute: update clock + prayer notifications
      if (now.second == 0) {
        _updateClock();
        _checkPrayerNotif();
      }

      // Midnight check: new day detected — refresh prayer times + verse
      final today = _todayKey();
      if (_lastTimerDate != today) {
        _lastTimerDate = today;
        debugPrint('🌙 [HOME] Midnight crossed — refreshing data');
        _boot(forceRefresh: true);
      }
    });
  }

  void _updateClock() {
    final now = DateTime.now();
    var h = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    localTime.value   = '$h:${now.minute.toString().padLeft(2,'0')}';
    localPeriod.value = now.hour >= 12 ? 'PM' : 'AM';

    // Mecca timezone: UTC+3 (Arabia Standard Time)
    // Calculate proper offset from current timezone
    final nowUtc = now.toUtc();
    final mecca = nowUtc.add(const Duration(hours: 3));
    h = mecca.hour > 12 ? mecca.hour - 12 : (mecca.hour == 0 ? 12 : mecca.hour);
    meccaTime.value   = '$h:${mecca.minute.toString().padLeft(2,'0')}';
    meccaPeriod.value = mecca.hour >= 12 ? 'PM' : 'AM';
  }

  // ─── Prayer notification ──────────────────────────────────────────────────
  void _checkPrayerNotif() {
    if (prayerTimes.isEmpty) return;
    
    try {
      final now  = DateTime.now();
      final hhmm = '${now.hour.toString().padLeft(2,'0')}:${now.minute.toString().padLeft(2,'0')}';
      final day  = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';

      for (final p in prayerTimes) {
        final fullTime = p['fullTime']?.toString();
        if (fullTime != hhmm) continue;

        final prayerName = p['name']?.toString() ?? '';
        final key = '${day}_${prayerName}_$hhmm';
        
        if (_shownNotifKeys.contains(key)) break;
        _shownNotifKeys.add(key);
        
        // Clean old notification keys (keep only today's)
        _shownNotifKeys.removeWhere((k) => !k.startsWith(day));

        _notificationService.showPrayerInAppNotification(
          prayerName: prayerName,
          prayerTime: '${p['time']} ${p['period']}',
        );
        break;
      }
    } catch (e) {
      debugPrint('⚠️ [HOME] Prayer notification error: $e');
    }
  }

  /// Retroactively checks and saves missed prayer notifications when the app is
  /// opened or resumed. Fixes the issue where prayers were not saved to history
  /// if the app was completely killed when the local alarm fired.
  void _syncMissedPrayerNotifs() async {
    if (prayerTimes.isEmpty) return;
    
    try {
      final now = DateTime.now();
      final currentFullTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final day = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // Check if user explicitly cleared history today. 
      // If yes, we skip re-syncing missed prayers completely to respect their action.
      final prefs = await SharedPreferences.getInstance();
      final clearedDate = prefs.getString('cleared_prayer_date');
      if (clearedDate == day) {
        _shownNotifKeys.removeWhere((k) => !k.startsWith(day));
        return;
      }

      // Check NotificationService history to see what was already saved today
      final existingPrayers = _notificationService.notificationHistory
          .where((e) => e['type'] == 'prayer')
          .map((e) => e['prayerName']?.toString() ?? '')
          .toSet();

      for (final p in prayerTimes) {
        final fullTime = p['fullTime']?.toString();
        final prayerName = p['name']?.toString();
        
        if (fullTime == null || prayerName == null) continue;

        // If this prayer's time has already passed today
        if (_cmpTime(fullTime, currentFullTime) <= 0) {
          final key = '${day}_${prayerName}_$fullTime';
          
          // And we haven't already processed it in memory, nor is it in the db history
          if (!_shownNotifKeys.contains(key) && !existingPrayers.contains(prayerName)) {
            
            _shownNotifKeys.add(key);
            
            // Retroactively save to history without showing a system notification
            // (system notification was already handled by OS local alarms)
            _notificationService.showPrayerInAppNotification(
              prayerName: prayerName,
              prayerTime: '${p['time']} ${p['period']}',
            );
            debugPrint('🕌 [HOME] Retroactively synced missed prayer: $prayerName');
          }
        }
      }
      
      // Clean old keys
      _shownNotifKeys.removeWhere((k) => !k.startsWith(day));
    } catch (e) {
      debugPrint('⚠️ [HOME] Missed prayer sync error: $e');
    }
  }

  // ─── Public refresh (manual pull-to-refresh bypasses cache) ───────────────
  Future<void> refreshPrayerTimes() async => _boot(forceRefresh: true);
  Future<void> refreshDailyVerse()   async => fetchDailyVerse();

  // ─── Daily Verse ──────────────────────────────────────────────────────────
  Future<void> fetchDailyVerse() async {
    try {
      isDailyVerseLoading.value = true;
      
      final r = await _apiService.get(ApiConstants.dailyVerse).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw 'Daily verse request timeout',
      );
      
      if (r['code'] == 200 && r['data'] != null) {
        final d = r['data'] as Map<String, dynamic>;

        // Arabic verse text
        final text = d['text']?.toString().trim();
        if (text != null && text.isNotEmpty) arabicVerse.value = text;

        // Surah name + ayah reference
        final surah = d['surah'];
        if (surah is Map<String, dynamic>) {
          final name = (surah['englishName'] ?? '').toString().trim();
          final ayah = d['numberInSurah'] ?? 1;
          if (name.isNotEmpty) surahInfo.value = 'SURAH $name \u2022 AYAH $ayah';
        }

        // Fetch English translation using global ayah number from Al-Quran Cloud
        final ayahNumber = d['number'];
        if (ayahNumber != null) {
          await _fetchVerseTranslation((ayahNumber as num).toInt());
        }

        // Persist verse cache
        final prefs = await SharedPreferences.getInstance();
        await _saveDailyVerseCache(prefs, _todayKey());

        // Removed: instant daily verse notification on app open.
        // The verse still displays inside the home screen — we only suppress
        // the system-tray push that fired the moment the user opened the app.
        // await _notificationService.showDailyVerseNotification(
        //   arabicText: arabicVerse.value,
        //   translation: verseTranslation.value,
        //   reference: surahInfo.value,
        // );
      }
    } catch (e) {
      debugPrint('⚠️ [HOME] Daily verse error: $e');
      // Keep existing cached verse on error
    } finally {
      isDailyVerseLoading.value = false;
    }
  }

  /// Fetches the English (Sahih International) translation for a given
  /// global ayah number from Al-Quran Cloud public API (no auth required).
  Future<void> _fetchVerseTranslation(int ayahNumber) async {
    try {
      final uri = Uri.parse(
        'https://api.alquran.cloud/v1/ayah/$ayahNumber/en.sahih',
      );
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (body['code'] == 200 && body['data'] != null) {
          final translation =
              (body['data']['text'] as String?)?.trim() ?? '';
          if (translation.isNotEmpty) {
            verseTranslation.value = '"$translation"';
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ [HOME] Verse translation fetch error: $e');
      // Keep existing value on error — no crash
    }
  }
}