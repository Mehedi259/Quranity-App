import 'package:flutter/foundation.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/api_constants.dart';

/// Raw API calls for authentication.
/// Returns raw [Map] — models are built in the Repository layer.
class AuthProvider {
  final DioClient _client = DioClient();

  // ─── Login ────────────────────────────────────────────────────────────────
  // Backend requires: { "email": "...", "password": "..." }
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    return await _client.post(
      ApiConstants.login,
      body: {'email': email, 'password': password},
    );
  }

  // ─── Register ─────────────────────────────────────────────────────────────
  // Postman body: { "full_name", "email", "password", "password2" }
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    return await _client.post(
      ApiConstants.register,
      body: {
        'full_name': fullName,
        'email': email,
        'password': password,
        'password2': confirmPassword, // backend expects "password2"
      },
    );
  }

  // ─── Verify Email OTP ─────────────────────────────────────────────────────
  // Postman body: { "email", "otp" }
  Future<Map<String, dynamic>> verifyEmail({
    required String email,
    required String otp,
  }) async {
    return await _client.post(
      ApiConstants.verifyEmail,
      body: {'email': email, 'otp': otp},
    );
  }

  // ─── Refresh Token ────────────────────────────────────────────────────────
  // Postman body: { "refresh": "..." }
  Future<Map<String, dynamic>> refreshToken({
    required String refresh,
  }) async {
    return await _client.post(
      ApiConstants.refreshToken,
      body: {'refresh': refresh},
    );
  }

  // ─── Get Profile ──────────────────────────────────────────────────────────
  // GET api/auth/me/  (Bearer token required)
  Future<Map<String, dynamic>> getProfile() async {
    return await _client.get(ApiConstants.profile);
  }

  // ─── Update Profile (multipart: picture + full_name) ──────────────────────
  // PATCH api/auth/profile/  (multipart: picture file + full_name text)
  Future<Map<String, dynamic>> updateProfile({
    String? fullName,
    String? picturePath,
  }) async {
    return await _client.multipartPatch(
      ApiConstants.updateProfile,
      fields: {if (fullName != null) 'full_name': fullName},
      filePath: picturePath,
      fileField: 'picture',
    );
  }

  // ─── Change Password ──────────────────────────────────────────────────────
  // Postman body: { "email", "old_password", "new_password", "confirm_password" }
  Future<Map<String, dynamic>> changePassword({
    required String email,
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    return await _client.post(
      ApiConstants.changePassword,
      body: {
        'email': email,
        'old_password': oldPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
  }

  // ─── Forgot Password ──────────────────────────────────────────────────────
  // Postman body: { "email" }
  Future<Map<String, dynamic>> forgotPassword({
    required String email,
  }) async {
    return await _client.post(
      ApiConstants.forgotPassword,
      body: {'email': email},
    );
  }

  // ─── Verify Forgot Password OTP ───────────────────────────────────────────
  // Postman body: { "email", "otp" }
  Future<Map<String, dynamic>> verifyForgotPasswordOTP({
    required String email,
    required String otp,
  }) async {
    return await _client.post(
      ApiConstants.verifyForgotPasswordOTP,
      body: {'email': email, 'otp': otp},
    );
  }

  // ─── Reset Password ───────────────────────────────────────────────────────
  // Postman body: { "token", "new_password", "confirm_password" }
  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    return await _client.post(
      ApiConstants.resetPassword,
      body: {
        'token': token,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
  }

  // ─── Delete Account ───────────────────────────────────────────────────────
  // DELETE api/auth/delete-account/  (Bearer token required)
  Future<Map<String, dynamic>> deleteAccount() async {
    return await _client.delete(ApiConstants.deleteAccount);
  }

  // ─── Google Token Login ───────────────────────────────────────────────────
  /// Sends Google idToken to backend for verification and authentication.
  /// Backend verifies the token with Google's servers and creates/logs in user.
  /// 
  /// Required: id_token (JWT from Google Sign-In SDK)
  /// Optional: email, full_name (used as fallback if token doesn't contain them)
  Future<Map<String, dynamic>> googleTokenLogin({
    required String idToken,
    String? email,
    String? fullName,
  }) async {
    final body = <String, dynamic>{'id_token': idToken};
    
    // Add optional fields if provided
    if (email != null && email.isNotEmpty) {
      body['email'] = email;
    }
    if (fullName != null && fullName.isNotEmpty) {
      body['full_name'] = fullName;
    }
    
    if (kDebugMode) debugPrint('[AUTH_PROVIDER] Google token login - Body: ${body.keys.toList()}');
    
    return await _client.post(
      ApiConstants.googleTokenLogin,
      body: body,
    );
  }




  // ─── Apple Token Login ────────────────────────────────────────────────────
  /// Sends Apple identityToken to backend for verification and authentication.
  /// Backend verifies the token with Apple's servers and creates/logs in user.
  /// 
  /// Required: identity_token (JWT from Sign in with Apple)
  /// Optional: email, full_name (only provided on FIRST sign-in by Apple)
  /// 
  /// Note: Apple only provides email/name on first sign-in. Subsequent sign-ins
  /// will have null values - backend must retrieve from existing user record.
  Future<Map<String, dynamic>> appleTokenLogin({
    required String idToken,
    String? email,
    String? fullName,
  }) async {
    // Backend expects 'identity_token' not 'id_token'
    final body = <String, dynamic>{'identity_token': idToken};
    
    // Add optional fields if provided (only on first sign-in)
    if (email != null && email.isNotEmpty) {
      body['email'] = email;
    }
    if (fullName != null && fullName.isNotEmpty) {
      body['full_name'] = fullName;
    }
    
    if (kDebugMode) debugPrint('[AUTH_PROVIDER] Apple token login - Body: ${body.keys.toList()}');
    
    return await _client.post(
      ApiConstants.appleTokenLogin,
      body: body,
    );
  }





}
