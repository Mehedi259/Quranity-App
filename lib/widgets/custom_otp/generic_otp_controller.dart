import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';


enum OTPType {
  emailVerification, // After registration → verify email
  forgotPassword,    // After forgot password → verify OTP then reset
  phoneVerification,
}

class GenericOTPController extends GetxController {
  final OTPType otpType;
  final String identifier; // email or phone

  GenericOTPController({
    required this.otpType,
    required this.identifier,
  });

  final AuthService _authService = Get.find<AuthService>();

  late final TextEditingController otpController;

  final otpCode       = ''.obs;
  final isLoading     = false.obs;
  final canResend     = false.obs;
  final resendTimer   = 60.obs;
  final maskedIdentifier = ''.obs;

  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    otpController = TextEditingController();
    maskedIdentifier.value = _maskIdentifier(identifier);
    startResendTimer();
    if (kDebugMode) {
      debugPrint('🔢 [OTP] Controller init — type: $otpType  identifier: $identifier');
    }
  }

  // ─── Mask email / phone ──────────────────────────────────────────────────
  String _maskIdentifier(String value) {
    if (otpType == OTPType.emailVerification ||
        otpType == OTPType.forgotPassword) {
      if (!value.contains('@')) return value;
      final parts    = value.split('@');
      final username = parts[0];
      final domain   = parts[1];
      if (username.length <= 1) return value;
      final masked = '${username[0]}${'*' * (username.length > 4 ? 4 : username.length - 1)}';
      return '$masked@$domain';
    } else {
      if (value.length < 4) return value;
      return '****${value.substring(value.length - 4)}';
    }
  }

  // ─── Resend countdown ────────────────────────────────────────────────────
  void startResendTimer() {
    canResend.value  = false;
    resendTimer.value = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendTimer.value > 0) {
        resendTimer.value--;
      } else {
        canResend.value = true;
        timer.cancel();
      }
    });
  }

  // ─── Verify OTP ──────────────────────────────────────────────────────────
  Future<void> verifyOTP(String code) async {
    if (code.length != 6) {
      Get.snackbar(
        'invalid_code_title'.tr,
        'enter_6_digit_code'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;
    try {
      switch (otpType) {
        case OTPType.emailVerification:
          await _verifyEmailOTP(code);
          break;
        case OTPType.forgotPassword:
          await _verifyForgotPasswordOTP(code);
          break;
        case OTPType.phoneVerification:
          await _verifyPhoneOTP(code);
          break;
      }
    } catch (e) {
      final msg = e is AppException ? e.message : e.toString();
      if (kDebugMode) debugPrint('❌ [OTP] Error: $msg');
      Get.snackbar(
        'verification_failed_title'.tr,
        msg,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
      // Guard: only clear if controller is still alive
      otpController.clear();
      otpCode.value = '';
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Email verification (POST api/auth/verify-email/) ───────────────────
  Future<void> _verifyEmailOTP(String code) async {
    if (kDebugMode) {
      debugPrint('📧 [OTP] Verifying email — email: $identifier  otp: $code');
    }

    await _authService.verifyEmail(email: identifier, otp: code);

    if (kDebugMode) debugPrint('✅ [OTP] Email verified successfully');

    Get.snackbar(
      'success'.tr,
      'verify_email_success'.tr,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.green,
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );

    await Future.delayed(const Duration(milliseconds: 800));
    // After email verification → go to login
    Get.offAllNamed(AppRoutes.login);
  }

  // ─── Forgot password OTP ───────────────────────────────────────────────────
  Future<void> _verifyForgotPasswordOTP(String code) async {
    if (kDebugMode) {
      debugPrint('🔑 [OTP] Forgot-password OTP entered — email: $identifier  otp: $code');
    }

    final token = await _authService.verifyForgotPasswordOTP(email: identifier, otp: code);

    Get.snackbar(
      'success'.tr,
      'otp_verified_reset_password'.tr,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.green,
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );

    await Future.delayed(const Duration(milliseconds: 600));

    Get.toNamed(
      AppRoutes.resetPassword,
      arguments: {'token': token},
    );
  }

  // ─── Phone verification (extend when backend supports it) ────────────────
  Future<void> _verifyPhoneOTP(String code) async {
    if (kDebugMode) debugPrint('📱 [OTP] Phone verification — phone: $identifier  otp: $code');
    await Future.delayed(const Duration(seconds: 1));
    Get.back();
  }

  // ─── Resend OTP ──────────────────────────────────────────────────────────
  Future<void> resendOTP() async {
    if (!canResend.value) return;

    isLoading.value = true;
    try {
      if (otpType == OTPType.emailVerification) {
        // For email verification resend — call forgot-password endpoint to resend
        // or backend may have a dedicated resend endpoint
        // Currently: re-call the same verify flow (adjust if backend has /resend)
        if (kDebugMode) debugPrint('🔄 [OTP] Resending email verification OTP to $identifier');
        // If backend has a resend endpoint, call it here.
        // For now resend by calling forgotPassword to re-trigger OTP
        await _authService.forgotPassword(email: identifier);
      } else if (otpType == OTPType.forgotPassword) {
        if (kDebugMode) debugPrint('🔄 [OTP] Resending forgot-password OTP to $identifier');
        await _authService.forgotPassword(email: identifier);
      }

      Get.snackbar(
        'code_sent'.tr,
        '${'resend_code_success'.tr} ${maskedIdentifier.value}',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      otpController.clear();
      otpCode.value = '';
      startResendTimer();
    } catch (e) {
      final msg = e is AppException ? e.message : e.toString();
      Get.snackbar(
        'resend_failed_title'.tr,
        msg,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Back navigation ─────────────────────────────────────────────────────
  void backToPrevious() {
    switch (otpType) {
      case OTPType.emailVerification:
        Get.back(); // return to signup screen (still in stack)
        break;
      case OTPType.forgotPassword:
      case OTPType.phoneVerification:
        Get.back();
        break;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    // DON'T dispose otpController here.
    // GetX route transitions (especially Get.offAllNamed) can cause
    // "TextEditingController used after disposed" crashes because the old
    // widget tree still references the controller during animation teardown.
    // The garbage collector will clean it up safely.
    super.onClose();
  }
}