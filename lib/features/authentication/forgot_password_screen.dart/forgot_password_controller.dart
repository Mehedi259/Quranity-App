import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:quranity/widgets/custom_otp/otp_helper.dart';

class ForgotPasswordController extends GetxController {
  final _authService = Get.find<AuthService>();

  // Text Controller
  final emailController = TextEditingController();

  // Observable Variables
  RxBool get isLoading => _authService.isLoading;

  // Email Validation
  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) return 'email_required'.tr;
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) return 'email_invalid'.tr;
    return null;
  }

  // Send Reset Link
  void sendResetLink() async {
    // Validate email
    final emailError = validateEmail(emailController.text);
    if (emailError != null) {
      Get.snackbar('validation_error'.tr, emailError,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 3));
      return;
    }

    try {
      if (kDebugMode) {
        debugPrint('🔑 [FORGOT PASSWORD] Calling POST api/auth/password/forgot/');
        debugPrint('🔑 [FORGOT PASSWORD] email: ${emailController.text.trim()}');
      }

      await _authService.forgotPassword(
        email: emailController.text.trim(),
      );

      if (kDebugMode) debugPrint('✅ [FORGOT PASSWORD] OTP sent successfully');

      // Success
      Get.snackbar('success'.tr, 'reset_link_sent'.tr,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 2));

      await Future.delayed(const Duration(milliseconds: 500));

      // Navigate to OTP Screen (if using OTP instead of email link)
      OTPHelper.navigateToForgotPasswordOTP(emailController.text.trim());
    } catch (e) {
      final message = e is AppException ? e.message : e.toString();
      if (kDebugMode) debugPrint('❌ [FORGOT PASSWORD] Error: $message');
      Get.snackbar('error'.tr, message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 3));
    }
  }

  // Navigate back to Sign In
  void navigateToSignIn() => Get.back();

  @override
  void onClose() {
    // DON'T dispose TextEditingControllers here.
    // GetX route transitions can cause "used after disposed" crashes because
    // the old widget tree still references these controllers during animation.
    super.onClose();
  }
}