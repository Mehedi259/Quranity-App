import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class RevenueCatConfig {
  RevenueCatConfig._();

  // Must match the RevenueCat dashboard identifier exactly. The dashboard
  // entitlement was created with a space ("quranity_ entitlement") and
  // identifiers cannot be renamed, so mirror it here.
  static const String entitlementId = 'quranity_ entitlement';

  static String get apiKey {
    if (Platform.isIOS || Platform.isMacOS) {
      final key = dotenv.env['REVENUECAT_APPLE_KEY'] ?? '';
      if (key.isEmpty) throw StateError('REVENUECAT_APPLE_KEY not set in .env');
      return key;
    } else if (Platform.isAndroid) {
      final key = dotenv.env['REVENUECAT_ANDROID_KEY'] ?? '';
      if (key.isEmpty) throw StateError('REVENUECAT_ANDROID_KEY not set in .env');
      return key;
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get apiKeySafe {
    try { return apiKey; } catch (_) { return ''; }
  }

  static bool get isConfigured => apiKeySafe.isNotEmpty;
}