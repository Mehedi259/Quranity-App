import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/core/network/api_constants.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:share_plus/share_plus.dart';
import '../../settings/account/subscription_screen/subscription_controller.dart';

class MenuDrawerController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();

  // ── Reactive user data — read from AuthService.currentUser ──────────────
  final userName          = 'User'.obs;
  final userRole          = 'Member'.obs;
  final profilePictureUrl = ''.obs;

  @override
  void onInit() {
    super.onInit();
    // 1. Show cached data instantly
    _syncUserData();
    // 2. Re-sync on every currentUser change (profile edit, refresh, etc.)
    ever(_authService.currentUser, (_) => _syncUserData());
    // 3. Re-sync on subscription status changes
    if (Get.isRegistered<SubscriptionController>()) {
      ever(Get.find<SubscriptionController>().hasActiveSubscription, (_) => _syncUserData());
    }
    // 4. Fetch fresh profile from API silently
    _fetchFreshProfile();
  }

  // Cache version — increments when profile picture changes
  int _cacheVersion = 0;

  /// Resolves a raw picture path to a full absolute URL with stable cache key.
  /// /media/profiles/img.jpg → http://host/media/profiles/img.jpg?v=<version>
  /// The ?v= param only changes when profile is updated (not on every screen open).
  String _resolveUrl(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    String url;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      url = raw;
    } else {
      final base = ApiConstants.baseUrl.endsWith('/')
          ? ApiConstants.baseUrl.substring(0, ApiConstants.baseUrl.length - 1)
          : ApiConstants.baseUrl;
      url = '$base$raw';
    }
    // Strip any existing ?v= param, then append stable cache version
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    final cleanUrl = uri.replace(queryParameters: {}).toString();
    // Remove trailing '?' if no other params
    final base2 = cleanUrl.endsWith('?') ? cleanUrl.substring(0, cleanUrl.length - 1) : cleanUrl;
    return '$base2?v=$_cacheVersion';
  }

  /// Pull latest name & picture from AuthService into local obs vars
  void _syncUserData() {
    final user = _authService.currentUser.value;
    if (user != null) {
      userName.value = user.fullName.isNotEmpty ? user.fullName : 'User';

      // Update role based on subscription status
      if (Get.isRegistered<SubscriptionController>()) {
        userRole.value = Get.find<SubscriptionController>().hasActiveSubscription.value
            ? 'Premium'
            : 'Member';
      } else {
        userRole.value = 'Member';
      }

      // Only increment cache version when the picture URL actually changes
      final newUrl = user.profilePicture ?? '';
      final oldUrl = profilePictureUrl.value.split('?').first; // strip old ?v=
      final newClean = _resolveUrl(newUrl).split('?').first;
      if (oldUrl.isNotEmpty && newClean != oldUrl) {
        _cacheVersion++;
      }

      profilePictureUrl.value = _resolveUrl(user.profilePicture);
      if (kDebugMode) {
        debugPrint('🗂️ [DRAWER] Synced: ${user.fullName} | role: ${userRole.value} | pic: ${profilePictureUrl.value}');
      }
    }
  }

  /// Fetch latest profile from API silently — no loading spinner shown.
  Future<void> _fetchFreshProfile() async {
    try {
      await _authService.getProfileSilently();
      if (kDebugMode) debugPrint('🗂️ [DRAWER] Fresh profile fetched from API');
    } catch (e) {
      if (kDebugMode) debugPrint('ℹ️ [DRAWER] Profile fetch skipped: $e');
    }
  }

  /// Call this every time the drawer is opened — fetches fresh data from API.
  void refreshProfile() {
    _syncUserData();       // show cached data instantly
    _fetchFreshProfile();  // then fetch fresh from API (async)
  }

  // ── Navigation ────────────────────────────────────────────────────────────
  void navigateToAccount()       => Get.toNamed(AppRoutes.accountScreen);
  void navigateToSettings()      => Get.toNamed(AppRoutes.settingsScreen);
  void navigateToSupport()       => Get.toNamed(AppRoutes.supportScreen);
  void navigateToAboutQuranity() => Get.toNamed(AppRoutes.aboutQuranityScreen);
  void navigateToLegal()         => Get.toNamed(AppRoutes.legalScreen);
  void closeDrawer()             => Get.back();

  // ── Share ─────────────────────────────────────────────────────────────────
  void shareApp() {
    Share.share(
      'Check out Quranity App! Download now from Play Store or App Store.',
      subject: 'Quranity App',
    );
  }

  // ── Rate ──────────────────────────────────────────────────────────────────
  // void rateApp() => RateAppDialog.show();

  // ── Logout ────────────────────────────────────────────────────────────────
  void logout() {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF2A2A2A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('logout'.tr, style: const TextStyle(color: Colors.white)),
        content: Text(
          'logout_confirmation'.tr,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr, style: const TextStyle(color: Color(0xFFCCA766))),
          ),
          TextButton(
            onPressed: () async {
              Get.back(); // close dialog
              Get.back(); // close drawer
              await _authService.logout();
              Get.offAllNamed(AppRoutes.registrationScreen);
            },
            child: Text('logout'.tr, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}