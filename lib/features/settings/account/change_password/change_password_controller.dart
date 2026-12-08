import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:quranity/core/services/storage_service.dart';
import 'package:quranity/app/theme/app_colors.dart';

class ChangePasswordController extends GetxController {
  final _authService  = Get.find<AuthService>();
  final _storage      = Get.find<StorageService>();

  // Form Controllers
  final currentPasswordController = TextEditingController();
  final newPasswordController     = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // Observable States
  final isCurrentPasswordVisible = false.obs;
  final isNewPasswordVisible     = false.obs;
  final isConfirmPasswordVisible = false.obs;

  RxBool get isLoading => _authService.isLoading;

  @override
  void onInit() {
    super.onInit();
    if (kDebugMode) debugPrint('📱 [CHANGE PASSWORD] Controller initialized');
  }

  @override
  void onClose() {
    // DON'T dispose TextEditingControllers here — GC handles it safely.
    super.onClose();
  }

  /// Toggle Current Password Visibility
  void toggleCurrentPasswordVisibility() =>
      isCurrentPasswordVisible.value = !isCurrentPasswordVisible.value;

  /// Toggle New Password Visibility
  void toggleNewPasswordVisibility() =>
      isNewPasswordVisible.value = !isNewPasswordVisible.value;

  /// Toggle Confirm Password Visibility
  void toggleConfirmPasswordVisibility() =>
      isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;

  /// Validate Form
  bool _validateForm() {
    final current = currentPasswordController.text.trim();
    final newPass  = newPasswordController.text.trim();
    final confirm  = confirmPasswordController.text.trim();

    if (current.isEmpty) { _showError('current_password_required'.tr); return false; }
    if (newPass.isEmpty)  { _showError('new_password_required'.tr);     return false; }
    if (newPass.length < 6) { _showError('password_too_short'.tr);      return false; }
    if (confirm.isEmpty)  { _showError('confirm_password_required'.tr); return false; }
    if (newPass != confirm) { _showError('passwords_do_not_match'.tr);  return false; }
    return true;
  }

  /// Change Password
  Future<void> changePassword() async {
    if (!_validateForm()) return;

    try {
      final email = await _storage.getUserEmail() ?? '';

      if (kDebugMode) {
        debugPrint('🔒 [CHANGE PASSWORD] Calling POST api/auth/password/change/');
        debugPrint('🔒 [CHANGE PASSWORD] email: $email');
      }

      await _authService.changePassword(
        email:           email,
        oldPassword:     currentPasswordController.text,
        newPassword:     newPasswordController.text,
        confirmPassword: confirmPasswordController.text,
      );

      if (kDebugMode) debugPrint('✅ [CHANGE PASSWORD] Success');

      currentPasswordController.clear();
      newPasswordController.clear();
      confirmPasswordController.clear();

      Get.dialog(
        Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Success Icon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.green,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'password_changed_title'.tr,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFamily: 'SF Pro',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'password_changed_message'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                    fontFamily: 'SF Pro',
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Get.back(); // Close dialog
                      Get.back(); // Go back to settings
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGold,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'ok'.tr,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        barrierDismissible: false,
      );
    } catch (e) {
      final message = e is AppException ? e.message : e.toString();
      if (kDebugMode) debugPrint('❌ [CHANGE PASSWORD] Error: $message');
      _showError(message);
    }
  }

  /// Forgot Password
  void forgotPassword() => Get.back(); // goes back, user can use Forgot Password from login

  /// Show Error Snackbar
  void _showError(String message) => Get.snackbar(
        'error'.tr, message,
        backgroundColor: Colors.red.withValues(alpha: 0.9),
        colorText: Colors.white,
        icon: const Icon(Icons.error, color: Colors.white),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

}
