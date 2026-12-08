import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../storage_service.dart';
import '../notification_service.dart';
import '../../../features/settings/account/subscription_screen/subscription_controller.dart';
import '../save_service.dart';
import '../../network/dio_client.dart';
import '../../../features/MuslimAIScreen/chat_Screen/chat_controller.dart';
import '../../../features/ShortsScreen/shorts_controller.dart';
import '../../../features/stories_screen/stories_controller.dart';

/// Global auth state manager.
/// Use Get.find<AuthService>() anywhere in the app.
class AuthService extends GetxService {
  final AuthRepository _repository = AuthRepository();
  final StorageService _storage = Get.find<StorageService>();

  // ─── Observable State ─────────────────────────────────────────────────────
  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading  = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Tell DioClient's interceptor how to clear in-memory auth state on
    // force-logout, without creating a circular import between the two.
    DioClient.onForceLogout = () {
      currentUser.value = null;
      isLoggedIn.value  = false;
    };
    _restoreSession();
  }

  /// Restores the previous session from SharedPreferences / SecureStorage.
  /// Called once when the app starts — no network call needed.
  void _restoreSession() {
    isLoggedIn.value = _storage.isLoggedIn;
    if (_storage.isLoggedIn) {
      // Rebuild a lightweight UserModel from cached SharedPreferences data
      currentUser.value = UserModel(
        id:             '',
        fullName:       _storage.userFullName,
        email:          _storage.userEmail,
        profilePicture: _storage.userPicture,
      );
      // Refresh profile silently in background with latest server data
      _refreshProfileSilently();
    }
  }

  /// Silently refreshes user profile from the server (access token required).
  /// Errors are swallowed — the cached data is always the fallback.
  Future<void> _refreshProfileSilently() async {
    await getProfileSilently();
  }

  // ─── Login ────────────────────────────────────────────────────────────────
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    try {
      final user = await _repository.login(email: email, password: password);
      currentUser.value = user;
      isLoggedIn.value  = true;

      // Sync notification token in background (don't await, don't block)
      _syncNotificationTokenSilently();
      
      // Sync login with RevenueCat
      if (Get.isRegistered<SubscriptionController>()) {
        Get.find<SubscriptionController>().onUserLogin(user.id);
      }
      
      // Reset limits state for new user
      if (Get.isRegistered<ShortsController>()) Get.find<ShortsController>().resetLimitState();
      if (Get.isRegistered<StoriesController>()) Get.find<StoriesController>().resetLimitState();

      return user;
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Google Token Login ───────────────────────────────────────────────────
  Future<UserModel> loginWithGoogleToken({
    required String idToken,
    String? fallbackEmail,
    String? fallbackName,
  }) async {
    isLoading.value = true;
    try {
      final user = await _repository.loginWithGoogleToken(
        idToken: idToken,
        fallbackEmail: fallbackEmail,
        fallbackName: fallbackName,
      );
      currentUser.value = user;
      isLoggedIn.value = true;

      // Sync notification token in background (don't await, don't block)
      _syncNotificationTokenSilently();
      
      // Sync login with RevenueCat
      if (Get.isRegistered<SubscriptionController>()) {
        Get.find<SubscriptionController>().onUserLogin(user.id);
      }
      
      // Reset limits state for new user
      if (Get.isRegistered<ShortsController>()) Get.find<ShortsController>().resetLimitState();
      if (Get.isRegistered<StoriesController>()) Get.find<StoriesController>().resetLimitState();
      
      return user;
    } catch (e) {
      // Re-throw the error so UI can handle it with proper message
      rethrow;
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Register ─────────────────────────────────────────────────────────────
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    isLoading.value = true;
    try {
      final user = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );
      currentUser.value = user;
      return user;
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Logout ───────────────────────────────────────────────────────────────
  Future<void> logout() async {
    isLoading.value = true;
    try {
      // ✅ Delete FCM token from backend BEFORE clearing session
      await _deleteNotificationTokenSilently();

      await _repository.logout();
      currentUser.value = null;
      isLoggedIn.value  = false;

      // Sync logout with RevenueCat
      if (Get.isRegistered<SubscriptionController>()) {
        Get.find<SubscriptionController>().onUserLogout();
      }

      // Clear saved Quran & Hadith bookmarks
      if (Get.isRegistered<SaveService>()) {
        await Get.find<SaveService>().clearAll();
      }

      // Clear in-memory chat messages if active
      if (Get.isRegistered<ChatController>()) {
        Get.find<ChatController>().messages.clear();
      }

      // Reset limits state 
      if (Get.isRegistered<ShortsController>()) Get.find<ShortsController>().resetLimitState();
      if (Get.isRegistered<StoriesController>()) Get.find<StoriesController>().resetLimitState();
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Notification Token Helpers ─────────────────────────────────────────────────

  /// Silently syncs FCM token after login — errors don't block the user.
  /// Runs in background with proper delay to ensure token is available.
  void _syncNotificationTokenSilently() {
    // Run in background after a small delay to ensure:
    // 1. Token is fully persisted to storage
    // 2. DioClient can read it from storage
    // 3. User sees home screen immediately (not blocked by notification sync)
    Future.delayed(const Duration(milliseconds: 500), () async {
      try {
        if (!Get.isRegistered<NotificationService>()) {
          debugPrint('ℹ️ [AUTH] NotificationService not registered, skipping token sync');
          return;
        }
        
        final notifService = Get.find<NotificationService>();
        await notifService.syncFCMTokenWithBackend();
        debugPrint('✅ [AUTH] Notification token synced successfully');
      } catch (e) {
        // Silently log error — don't block user experience
        if (kDebugMode) {
          debugPrint('⚠️ [AUTH] Notification token sync failed (non-blocking): $e');
        }
      }
    });
  }

  /// Silently deletes FCM token on logout — errors don't block logout.
  Future<void> _deleteNotificationTokenSilently() async {
    try {
      final notifService = Get.find<NotificationService>();
      await notifService.deleteTokenFromBackend();
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ [AUTH] Notification token delete skipped: $e');
    }
  }

  // ─── Verify Email ─────────────────────────────────────────────────────────
  Future<String> verifyEmail({
    required String email,
    required String otp,
  }) async {
    isLoading.value = true;
    try {
      return await _repository.verifyEmail(email: email, otp: otp);
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Forgot Password ──────────────────────────────────────────────────────
  Future<String> forgotPassword({required String email}) async {
    isLoading.value = true;
    try {
      return await _repository.forgotPassword(email: email);
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Verify Forgot Password OTP ───────────────────────────────────────────
  Future<String> verifyForgotPasswordOTP({
    required String email,
    required String otp,
  }) async {
    isLoading.value = true;
    try {
      return await _repository.verifyForgotPasswordOTP(email: email, otp: otp);
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Reset Password ───────────────────────────────────────────────────────
  Future<String> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    isLoading.value = true;
    try {
      return await _repository.resetPassword(
        token: token,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Get Profile ──────────────────────────────────────────────────────────
  Future<UserModel> getProfile() async {
    isLoading.value = true;
    try {
      final user = await _repository.getProfile();
      currentUser.value = user;
      // ── Persist latest data to cache so it survives app restarts ──
      await _storage.saveUserFullName(user.fullName);
      await _storage.saveUserEmail(user.email);
      if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
        await _storage.saveUserPicture(user.profilePicture!);
      }
      if (Get.isRegistered<SubscriptionController>()) {
        Get.find<SubscriptionController>().onUserLogin(user.id);
      }
      return user;
    } finally {
      isLoading.value = false;
    }
  }

  /// Silent version — fetches fresh profile without toggling isLoading.
  /// Used by drawer/background refreshes so home screen loader doesn't flicker.
  Future<void> getProfileSilently() async {
    try {
      final user = await _repository.getProfile();
      currentUser.value = user;
      await _storage.saveUserFullName(user.fullName);
      await _storage.saveUserEmail(user.email);
      if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
        await _storage.saveUserPicture(user.profilePicture!);
      }
      if (Get.isRegistered<SubscriptionController>()) {
        Get.find<SubscriptionController>().onUserLogin(user.id);
      }
      if (kDebugMode) debugPrint('✅ [AUTH] Profile fetched silently');
    } catch (e) {
      if (kDebugMode) debugPrint('ℹ️ [AUTH] Silent getProfile skipped: $e');
    }
  }

  // ─── Update Profile ───────────────────────────────────────────────────────
  Future<UserModel> updateProfile({
    String? fullName,
    String? picturePath,
  }) async {
    isLoading.value = true;
    try {
      final user = await _repository.updateProfile(
        fullName: fullName,
        picturePath: picturePath,
      );

      // Update currentUser with PATCH response immediately
      currentUser.value = user;

      // Persist to local cache
      await _storage.saveUserFullName(user.fullName);
      await _storage.saveUserEmail(user.email);
      if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
        await _storage.saveUserPicture(user.profilePicture!);
      }

      // Fetch full fresh profile from API — the PATCH response may be partial.
      // This ensures currentUser gets the complete picture URL from server,
      // which triggers ever() in MenuDrawerController → drawer auto-updates.
      await getProfileSilently();

      return currentUser.value ?? user;
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Change Password ──────────────────────────────────────────────────────
  Future<String> changePassword({
    required String email,
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    isLoading.value = true;
    try {
      return await _repository.changePassword(
        email: email,
        oldPassword: oldPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Delete Account ───────────────────────────────────────────────────────
  Future<void> deleteAccount() async {
    isLoading.value = true;
    try {
      await _repository.deleteAccount();
      currentUser.value = null;
      isLoggedIn.value  = false;
    } finally {
      isLoading.value = false;
    }
  }




  // ─── Apple Token Login ────────────────────────────────────────────────────
  Future<UserModel> loginWithAppleToken({
    required String idToken,
    String? fallbackEmail,
    String? fallbackName,
  }) async {
    isLoading.value = true;
    try {
      final user = await _repository.loginWithAppleToken(
        idToken:       idToken,
        fallbackEmail: fallbackEmail,
        fallbackName:  fallbackName,
      );
      currentUser.value = user;
      isLoggedIn.value  = true;

      // Sync notification token in background (don't await, don't block)
      _syncNotificationTokenSilently();
      
      // Sync login with RevenueCat
      if (Get.isRegistered<SubscriptionController>()) {
        Get.find<SubscriptionController>().onUserLogin(user.id);
      }

      // Reset limits state for new user
      if (Get.isRegistered<ShortsController>()) Get.find<ShortsController>().resetLimitState();
      if (Get.isRegistered<StoriesController>()) Get.find<StoriesController>().resetLimitState();

      return user;
    } catch (e) {
      // Re-throw the error so UI can handle it with proper message
      rethrow;
    } finally {
      isLoading.value = false;
    }
  }

}


