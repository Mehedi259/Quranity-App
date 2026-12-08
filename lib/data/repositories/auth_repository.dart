import 'package:flutter/foundation.dart';
import '../../core/network/app_exceptions.dart';
import '../../core/services/storage_service.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import 'package:get/get.dart';

/// Bridges [AuthProvider] (raw API) and the Controllers.
class AuthRepository {
  final AuthProvider _provider = AuthProvider();
  final StorageService _storage = Get.find<StorageService>();

  // ─── Login ────────────────────────────────────────────────────────────────
  /// Django Simple JWT response: { "access": "...", "refresh": "..." }
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final json = await _provider.login(email: email, password: password);

    final accessToken  = json['access']  as String? ?? json['access_token']  as String?;
    final refreshToken = json['refresh'] as String? ?? json['refresh_token'] as String?;

    if (accessToken == null || accessToken.isEmpty) {
      final msg = json['detail'] as String? ??
          json['message'] as String? ??
          'Login failed. Please check your credentials.';
      throw AppException(msg);
    }

    await _storage.saveAccessToken(accessToken);
    if (refreshToken != null) await _storage.saveRefreshToken(refreshToken);

    final user = json.containsKey('user')
        ? UserModel.fromJson(json)
        : UserModel(
            id: json['user_id']?.toString() ?? '',
            fullName: json['full_name'] as String? ?? '',
            email: email,
            accessToken: accessToken,
            refreshToken: refreshToken,
          );

    await _storage.saveUserId(user.id);
    await _storage.saveUserEmail(user.email);
    await _storage.saveUserFullName(user.fullName);
    if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
      await _storage.saveUserPicture(user.profilePicture!);
    }
    await _storage.setLoggedIn(true);
    return user;
  }

  // ─── Register ─────────────────────────────────────────────────────────────
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final json = await _provider.register(
      fullName: fullName,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
    );
    _assertSuccess(json);
    return UserModel.fromJson(json['data'] is Map ? json['data'] as Map<String, dynamic> : json);
  }

  // ─── Logout (local only — no logout endpoint in Postman) ─────────────────
  Future<void> logout() async {
    await _storage.clearAll();
  }

  // ─── Verify Email ─────────────────────────────────────────────────────────
  Future<String> verifyEmail({
    required String email,
    required String otp,
  }) async {
    final json = await _provider.verifyEmail(email: email, otp: otp);
    return json['message'] as String? ?? json['detail'] as String? ?? 'Email verified successfully.';
  }

  // ─── Refresh Token ────────────────────────────────────────────────────────
  Future<String> refreshAccessToken() async {
    final refresh = await _storage.getRefreshToken();
    if (refresh == null) throw const UnauthorizedException();
    final json = await _provider.refreshToken(refresh: refresh);
    final newAccess = json['access'] as String?;
    if (newAccess == null) throw const UnauthorizedException('Token refresh failed.');
    await _storage.saveAccessToken(newAccess);
    return newAccess;
  }

  // ─── Get Profile ──────────────────────────────────────────────────────────
  Future<UserModel> getProfile() async {
    final json = await _provider.getProfile();
    return UserModel.fromJson(json);
  }

  // ─── Update Profile ───────────────────────────────────────────────────────
  Future<UserModel> updateProfile({
    String? fullName,
    String? picturePath,
  }) async {
    final json = await _provider.updateProfile(
      fullName: fullName,
      picturePath: picturePath,
    );
    return UserModel.fromJson(json);
  }

  // ─── Change Password ──────────────────────────────────────────────────────
  Future<String> changePassword({
    required String email,
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final json = await _provider.changePassword(
      email: email,
      oldPassword: oldPassword,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
    return json['message'] as String? ?? json['detail'] as String? ?? 'Password changed successfully.';
  }

  // ─── Forgot Password ──────────────────────────────────────────────────────
  Future<String> forgotPassword({required String email}) async {
    final json = await _provider.forgotPassword(email: email);
    return json['message'] as String? ?? json['detail'] as String? ?? 'OTP sent to your email.';
  }

  // ─── Verify Forgot Password OTP ───────────────────────────────────────────
  Future<String> verifyForgotPasswordOTP({
    required String email,
    required String otp,
  }) async {
    final json = await _provider.verifyForgotPasswordOTP(email: email, otp: otp);
    final token = json['token'] as String?;
    if (token == null || token.isEmpty) {
      throw AppException(json['detail'] as String? ?? json['message'] as String? ?? 'OTP Verification failed');
    }
    return token;
  }

  // ─── Reset Password ───────────────────────────────────────────────────────
  Future<String> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final json = await _provider.resetPassword(
      token: token,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
    return json['message'] as String? ?? json['detail'] as String? ?? 'Password reset successfully.';
  }

  // ─── Delete Account ───────────────────────────────────────────────────────
  Future<void> deleteAccount() async {
    await _provider.deleteAccount();
    await _storage.clearAll();
  }

  // ─── Google Token Login ───────────────────────────────────────────────────
  /// Authenticates user via Google Sign-In token.
  /// 
  /// Flow:
  /// 1. Send idToken + email/name to backend
  /// 2. Backend verifies token with Google servers
  /// 3. Backend returns access/refresh tokens
  /// 4. Save tokens and user data to local storage
  /// 5. Return UserModel
  Future<UserModel> loginWithGoogleToken({
    required String idToken,
    String? fallbackEmail,
    String? fallbackName,
  }) async {
    if (kDebugMode) debugPrint('[AUTH_REPO] Google token login started');

    final json = await _provider.googleTokenLogin(
      idToken: idToken,
      email: fallbackEmail,
      fullName: fallbackName,
    );

    // Extract tokens from response
    final accessToken = json['access'] as String? ?? json['access_token'] as String?;
    final refreshToken = json['refresh'] as String? ?? json['refresh_token'] as String?;

    // Validate access token
    if (accessToken == null || accessToken.isEmpty) {
      final msg = json['detail'] as String? ??
          json['message'] as String? ??
          'Google login failed. Please try again.';
      if (kDebugMode) debugPrint('[AUTH_REPO] ❌ Google login failed: $msg');
      throw AppException(msg);
    }

    if (kDebugMode) debugPrint('[AUTH_REPO] ✅ Tokens received, saving to storage...');

    // Save tokens to secure storage
    await _storage.saveAccessToken(accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.saveRefreshToken(refreshToken);
    }

    // Build user model from response
    final user = json.containsKey('user')
        ? UserModel.fromJson(json)
        : UserModel(
            id: json['user_id']?.toString() ?? '',
            fullName: (json['full_name'] as String?) ?? (fallbackName ?? ''),
            email: (json['email'] as String?) ?? (fallbackEmail ?? ''),
            accessToken: accessToken,
            refreshToken: refreshToken,
            profilePicture: json['picture'] as String?,
          );

    // Save user data to local storage for offline access
    await _storage.saveUserId(user.id);
    await _storage.saveUserEmail(user.email);
    await _storage.saveUserFullName(user.fullName);
    if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
      await _storage.saveUserPicture(user.profilePicture!);
    }
    await _storage.setLoggedIn(true);

    if (kDebugMode) debugPrint('[AUTH_REPO] ✅ Google login complete - User: ${user.email}');
    return user;
  }




  // ─── Helper ───────────────────────────────────────────────────────────────
  void _assertSuccess(Map<String, dynamic> json) {
    final success = json['success'] as bool? ?? true; // assume success if key missing
    if (!success) {
      final message = json['message'] as String? ?? json['detail'] as String? ?? 'Something went wrong.';
      throw AppException(message);
    }
  }


  // ─── Apple Token Login ────────────────────────────────────────────────────
  /// Authenticates user via Apple Sign-In token.
  /// 
  /// Flow:
  /// 1. Send identityToken + email/name to backend
  /// 2. Backend verifies token with Apple servers
  /// 3. Backend returns access/refresh tokens
  /// 4. Save tokens and user data to local storage
  /// 5. Return UserModel
  /// 
  /// Note: Apple only provides email/name on FIRST sign-in. Backend must
  /// retrieve from existing user record on subsequent sign-ins.
  Future<UserModel> loginWithAppleToken({
    required String idToken,
    String? fallbackEmail,
    String? fallbackName,
  }) async {
    if (kDebugMode) debugPrint('[AUTH_REPO] Apple token login started');

    final json = await _provider.appleTokenLogin(
      idToken: idToken,
      email: fallbackEmail,
      fullName: fallbackName,
    );

    // Extract tokens from response
    final accessToken  = json['access']  as String? ?? json['access_token']  as String?;
    final refreshToken = json['refresh'] as String? ?? json['refresh_token'] as String?;

    // Validate access token
    if (accessToken == null || accessToken.isEmpty) {
      final msg = json['detail'] as String? ??
          json['message'] as String? ??
          'Apple login failed. Please try again.';
      if (kDebugMode) debugPrint('[AUTH_REPO] ❌ Apple login failed: $msg');
      throw AppException(msg);
    }

    if (kDebugMode) debugPrint('[AUTH_REPO] ✅ Tokens received, saving to storage...');

    // Save tokens to secure storage
    await _storage.saveAccessToken(accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.saveRefreshToken(refreshToken);
    }

    // Build user model from response
    final user = json.containsKey('user')
        ? UserModel.fromJson(json)
        : UserModel(
            id:             json['user_id']?.toString() ?? '',
            fullName:       (json['full_name'] as String?) ?? (fallbackName ?? ''),
            email:          (json['email'] as String?)    ?? (fallbackEmail ?? ''),
            accessToken:    accessToken,
            refreshToken:   refreshToken,
            profilePicture: json['picture'] as String?,
          );

    // Save user data to local storage for offline access
    await _storage.saveUserId(user.id);
    await _storage.saveUserEmail(user.email);
    await _storage.saveUserFullName(user.fullName);
    if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
      await _storage.saveUserPicture(user.profilePicture!);
    }
    await _storage.setLoggedIn(true);

    if (kDebugMode) debugPrint('[AUTH_REPO] ✅ Apple login complete - User: ${user.email}');
    return user;
  }


}
