import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';


class ResetPasswordController extends GetxController {
  final _authService = Get.find<AuthService>();

  final newPasswordController     = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final isNewPasswordHidden     = true.obs;
  final isConfirmPasswordHidden = true.obs;

  RxBool get isLoading => _authService.isLoading;

  String token = '';

  @override
  void onInit() {
    super.onInit();
    final arguments = Get.arguments;
    if (arguments != null && arguments is Map) {
      token = arguments['token'] ?? '';
    }
    if (kDebugMode) {
      debugPrint('🔑 [RESET PASSWORD] token=$token');
    }
  }

  void toggleNewPasswordVisibility()     => isNewPasswordHidden.value     = !isNewPasswordHidden.value;
  void toggleConfirmPasswordVisibility() => isConfirmPasswordHidden.value = !isConfirmPasswordHidden.value;

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'password_required'.tr;
    if (value.length < 8) return 'password_too_short'.tr;
    return null;
  }

  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) return 'confirm_password_required'.tr;
    if (value != newPasswordController.text) return 'password_mismatch'.tr;
    return null;
  }

  void resetPassword() async {
    final passwordError        = validatePassword(newPasswordController.text);
    final confirmPasswordError = validateConfirmPassword(confirmPasswordController.text);

    if (passwordError != null) {
      Get.snackbar('validation_error'.tr, passwordError,
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (confirmPasswordError != null) {
      Get.snackbar('validation_error'.tr, confirmPasswordError,
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    try {
      if (kDebugMode) {
        debugPrint('🔑 [RESET PASSWORD] Calling POST api/auth/password/reset/');
        debugPrint('🔑 [RESET PASSWORD] token=$token');
      }

      await _authService.resetPassword(
        token: token,
        newPassword: newPasswordController.text,
        confirmPassword: confirmPasswordController.text,
      );

      if (kDebugMode) debugPrint('✅ [RESET PASSWORD] Password reset successfully');

      FocusScope.of(Get.context!).unfocus();
      Get.rawSnackbar(
          message: 'password_reset_success'.tr,
          backgroundColor: Colors.green,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(milliseconds: 1000));
      await Future.delayed(const Duration(milliseconds: 1100));
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      final message = e is AppException ? e.message : e.toString();
      if (kDebugMode) debugPrint('❌ [RESET PASSWORD] Error: $message');
      Get.snackbar('error'.tr, message,
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  @override
  void onClose() {
    // DON'T dispose TextEditingControllers here — GC handles it safely.
    super.onClose();
  }
}