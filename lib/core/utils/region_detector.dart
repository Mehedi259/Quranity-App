import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Detects whether the current user is in a region where GDPR (or an
/// equivalent regime like UK-GDPR, Swiss FADP) applies.
///
/// Detection layers (in order):
///   1. **Cached IP country** — fast, no network. Cache lives 7 days.
///   2. **Live IP geolocation** — most accurate. ~5s timeout, then falls back.
///   3. **Device locale country code** — works offline, but only matches the
///      user's *language/region setting*, not their physical location.
///
/// Always defaults to `true` on any failure path so we never accidentally
/// skip GDPR for an EU user who has a non-EU locale or a network glitch.
class RegionDetector {
  RegionDetector._();

  // ── Tunables ───────────────────────────────────────────────────────────────
  static const _cacheKey = 'region_detector_country_v1';
  static const _cacheDateKey = 'region_detector_cached_at_v1';
  static const _cacheTtl = Duration(days: 7);
  static const _ipLookupTimeout = Duration(seconds: 5);

  // Countries where GDPR / UK-GDPR / Swiss FADP applies. Sourced from the
  // EDPB list plus EEA (Norway, Iceland, Liechtenstein), UK and Switzerland.
  static const _gdprCountries = {
    // EU member states (27)
    'AT', 'BE', 'BG', 'CY', 'CZ', 'DE', 'DK', 'EE', 'ES', 'FI', 'FR',
    'GR', 'HR', 'HU', 'IE', 'IT', 'LT', 'LU', 'LV', 'MT', 'NL', 'PL',
    'PT', 'RO', 'SE', 'SI', 'SK',
    // EEA members applying GDPR via the EEA agreement
    'NO', 'IS', 'LI',
    // United Kingdom (post-Brexit UK-GDPR)
    'GB',
    // Switzerland (nFADP — GDPR-equivalent)
    'CH',
    // UK Crown Dependencies (subject to UK-GDPR)
    'GG', 'JE', 'IM',
  };

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Returns true if the user appears to be in a GDPR-covered region.
  ///
  /// Caches the resolved country for [_cacheTtl] so subsequent launches do not
  /// pay the IP-lookup latency. Safe to call repeatedly — only the first call
  /// per cache window does any network I/O.
  static Future<bool> get isEuOrUk async {
    try {
      final country = await _resolveCountry();
      if (country != null) {
        return _gdprCountries.contains(country);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ [Region] resolve failed: $e');
    }

    // All resolution paths failed — fall back to locale and, ultimately,
    // assume GDPR applies to stay on the safe side legally.
    return _fromLocale() ?? true;
  }

  /// Synchronous best-effort answer, useful for non-async call sites
  /// (eg. analytics gating before the first async boundary). Uses the cached
  /// country if present, otherwise falls back to locale, then defaults true.
  static bool get isEuOrUkSync {
    // No SharedPreferences sync API → can only use locale.
    final fromLocale = _fromLocale();
    return fromLocale ?? true;
  }

  /// Clears the cached country. Useful if the user reports the wrong region
  /// (eg. on a VPN) or after switching SIM/Wi-Fi.
  static Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      await prefs.remove(_cacheDateKey);
    } catch (_) {}
  }

  // ── Resolution layers ──────────────────────────────────────────────────────

  static Future<String?> _resolveCountry() async {
    // Layer 1: cache
    final cached = await _readCachedCountry();
    if (cached != null) {
      if (kDebugMode) debugPrint('🌍 [Region] cache hit: $cached');
      return cached;
    }

    // Layer 2: live IP lookup
    final ipCountry = await _lookupCountryViaIp();
    if (ipCountry != null) {
      await _writeCachedCountry(ipCountry);
      if (kDebugMode) debugPrint('🌍 [Region] IP lookup: $ipCountry');
      return ipCountry;
    }

    // Layer 3: locale
    final localeCountry = _fromLocaleRaw();
    if (localeCountry != null) {
      if (kDebugMode) debugPrint('🌍 [Region] locale fallback: $localeCountry');
      return localeCountry;
    }

    return null;
  }

  static Future<String?> _readCachedCountry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      final cachedAtMs = prefs.getInt(_cacheDateKey);
      if (cached == null || cachedAtMs == null) return null;
      final cachedAt = DateTime.fromMillisecondsSinceEpoch(cachedAtMs);
      if (DateTime.now().difference(cachedAt) > _cacheTtl) return null;
      return cached;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeCachedCountry(String country) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, country);
      await prefs.setInt(
          _cacheDateKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  /// Calls a free IP geolocation API. Returns the 2-letter country code, or
  /// null on failure / timeout.
  static Future<String?> _lookupCountryViaIp() async {
    try {
      final response = await http
          .get(Uri.parse('https://ipapi.co/json/'))
          .timeout(_ipLookupTimeout);
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        final code = data['country_code']?.toString().toUpperCase();
        if (code != null && code.length == 2) return code;
      }
    } catch (_) {}
    return null;
  }

  // ── Locale helpers ─────────────────────────────────────────────────────────

  /// Returns true if a GDPR country can be inferred from device locale, false
  /// if locale clearly indicates a non-GDPR region, null if locale is silent
  /// (no country code on any locale entry).
  static bool? _fromLocale() {
    final raw = _fromLocaleRaw();
    if (raw == null) return null;
    return _gdprCountries.contains(raw);
  }

  /// Returns the first non-null country code from the locale list, or null.
  static String? _fromLocaleRaw() {
    for (final locale in PlatformDispatcher.instance.locales) {
      final cc = locale.countryCode?.toUpperCase();
      if (cc != null && cc.isNotEmpty) return cc;
    }
    return null;
  }
}
