import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:quranity/core/services/storage_service.dart';

class LoginController extends GetxController {
  final _authService = Get.find<AuthService>();
  final _storage     = Get.find<StorageService>();

  final emailController    = TextEditingController();
  final passwordController = TextEditingController();

  final isPasswordHidden  = true.obs;
  final isRememberMe      = false.obs;

  /// Inline error message shown on the login screen
  final errorMessage = ''.obs;

  // Mirror AuthService loading state so Obx in the screen can react
  RxBool get isLoading => _authService.isLoading;

  void togglePasswordVisibility() =>
      isPasswordHidden.value = !isPasswordHidden.value;

  void toggleRememberMe() =>
      isRememberMe.value = !isRememberMe.value;

  @override
  void onInit() {
    super.onInit();
    // Restore remembered email if it was saved previously
    final savedEmail = _storage.rememberedEmail;
    if (savedEmail.isNotEmpty) {
      emailController.text = savedEmail;
      isRememberMe.value = true;
    }
  }

  Future<void> signIn() async {
    if (kDebugMode) debugPrint('🟡 [LOGIN] signIn() method called');

    // Clear any previous error
    errorMessage.value = '';

    // ── Validation ────────────────────────────────────────────────────────────
    if (emailController.text.trim().isEmpty) {
      _showError('enter_email_error'.tr);
      return;
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(emailController.text.trim())) {
      _showError('email_invalid'.tr);
      return;
    }

    if (passwordController.text.trim().isEmpty) {
      _showError('enter_password_error'.tr);
      return;
    }

    try {
      // ── Real API call ─────────────────────────────────────────────────────
      if (kDebugMode) {
        debugPrint('🔐 [LOGIN] Calling POST api/auth/login/');
        debugPrint('🔐 [LOGIN] email: ${emailController.text.trim()}');
      }

      await _authService.login(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (kDebugMode) debugPrint('✅ [LOGIN] Success — navigating to Home');

      // Save or clear remembered email based on checkbox
      if (isRememberMe.value) {
        await _storage.saveRememberEmail(emailController.text.trim());
      } else {
        await _storage.clearRememberEmail();
      }

      Get.offAllNamed(AppRoutes.home);

      // Show success snackbar after navigation
      Future.delayed(const Duration(milliseconds: 300), () {
        Get.snackbar(
          'success'.tr, 'login_success'.tr,
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          icon: const Icon(Icons.check_circle, color: Colors.white),
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
          duration: const Duration(seconds: 2),
        );
      });
    } catch (e, stackTrace) {
      String message = e is AppException ? e.message : e.toString();
      
      final lowerMsg = message.toLowerCase();
      if (lowerMsg.contains('unauthorized') ||
          lowerMsg.contains('no active account') ||
          lowerMsg.contains('401') ||
          lowerMsg.contains('credentials') ||
          lowerMsg.contains('invalid')) {
        message = 'invalid_credentials'.tr;
      } else if (lowerMsg.contains('500') ||
                 lowerMsg.contains('internal server') ||
                 lowerMsg.contains('server error')) {
        message = 'error_general'.tr;
      }

      if (kDebugMode) {
        debugPrint('❌ [LOGIN] Error: $message');
        debugPrint('❌ [LOGIN] Type: ${e.runtimeType}');
        debugPrint('❌ [LOGIN] StackTrace:\n$stackTrace');
      }
      errorMessage.value = message;
      _showError(message);
    }
  }

  void _showError(String message) {
    Get.snackbar(
      'error_title'.tr,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.red,
      colorText: Colors.white,
    );
  }

  void navigateToForgotPassword() => Get.toNamed(AppRoutes.forgotPassword);
  void navigateToSignUp()         => Get.toNamed(AppRoutes.signup);

  @override
  void onClose() {
    // DON'T dispose TextEditingControllers here.
    // GetX route transitions can cause "used after disposed" crashes because
    // the old widget tree still references these controllers during animation.
    // The garbage collector will clean them up safely.
    super.onClose();
  }
}