import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/app_exceptions.dart';
import '../../../core/services/auth_service/auth_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../widgets/custom_otp/otp_helper.dart';

class SignupController extends GetxController {
  final _authService = Get.find<AuthService>();
  final _storage     = Get.find<StorageService>();

  // ── Text Controllers ──────────────────────────────────────────────────────
  final fullNameController        = TextEditingController();
  final emailController           = TextEditingController();
  final passwordController        = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // ── Observables ───────────────────────────────────────────────────────────
  final isPasswordHidden        = true.obs;
  final isConfirmPasswordHidden = true.obs;
  final isTermsAccepted         = false.obs;
  final isRememberMe            = false.obs;

  RxBool get isLoading => _authService.isLoading;

  // ── Toggles ───────────────────────────────────────────────────────────────
  void togglePasswordVisibility()        => isPasswordHidden.value        = !isPasswordHidden.value;
  void toggleConfirmPasswordVisibility() => isConfirmPasswordHidden.value = !isConfirmPasswordHidden.value;
  void toggleTermsAccepted()             => isTermsAccepted.value         = !isTermsAccepted.value;
  void toggleRememberMe()                => isRememberMe.value            = !isRememberMe.value;

  // ── Validators ────────────────────────────────────────────────────────────
  String? validateFullName(String? v) {
    if (v == null || v.trim().isEmpty) return 'empty_name'.tr;
    if (v.trim().length < 3)          return 'empty_name'.tr;
    return null;
  }

  String? validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'email_required'.tr;
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v.trim()))
      return 'email_invalid'.tr;
    return null;
  }

  String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'password_required'.tr;
    if (v.length < 8)           return 'password_min_length'.tr;
    return null;
  }

  String? validateConfirmPassword(String? v) {
    if (v == null || v.isEmpty)       return 'confirm_password_required'.tr;
    if (v != passwordController.text) return 'password_mismatch'.tr;
    return null;
  }

  // ── Sign Up ───────────────────────────────────────────────────────────────
  Future<void> signUp() async {
    if (!isTermsAccepted.value) {
      _showError('terms_not_accepted'.tr);
      return;
    }

    final firstError = [
      validateFullName(fullNameController.text),
      validateEmail(emailController.text),
      validatePassword(passwordController.text),
      validateConfirmPassword(confirmPasswordController.text),
    ].firstWhere((e) => e != null, orElse: () => null);

    if (firstError != null) {
      _showError(firstError);
      return;
    }

    try {
      if (kDebugMode) {
        debugPrint('📝 [REGISTER] POST ${ApiConstants.register}');
        debugPrint('📝 [REGISTER] email: ${emailController.text.trim()}');
      }

      await _authService.register(
        fullName:        fullNameController.text.trim(),
        email:           emailController.text.trim(),
        password:        passwordController.text,
        confirmPassword: confirmPasswordController.text,
      );

      if (kDebugMode) debugPrint('✅ [REGISTER] Success — navigating to OTP');

      final email = emailController.text.trim();
      Get.snackbar(
        'success'.tr,
        '${'otp_sent_to'.tr}$email',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        icon: const Icon(Icons.check_circle, color: Colors.white),
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

      // Save email for login screen if Remember Me is checked
      if (isRememberMe.value) {
        await _storage.saveRememberEmail(emailController.text.trim());
      } else {
        await _storage.clearRememberEmail();
      }

      OTPHelper.navigateToEmailVerification(emailController.text.trim());
    } catch (e) {
      final message = e is AppException ? e.message : e.toString();
      if (kDebugMode) debugPrint('❌ [REGISTER] $message');
      _showError(message);
    }
  }

  void navigateToSignIn() => Get.toNamed(AppRoutes.login);

  void _showError(String message) => Get.snackbar(
    'error'.tr, message,
    snackPosition: SnackPosition.TOP,
    backgroundColor: Colors.red,
    colorText: Colors.white,
    duration: const Duration(seconds: 3),
  );

  @override
  void onClose() {
    // DON'T dispose TextEditingControllers here — GC handles it safely.
    super.onClose();
  }
}