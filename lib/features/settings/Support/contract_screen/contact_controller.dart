import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../data/repositories/feedback_repository.dart';

class ContactSupportController extends GetxController {
  // ── Form Controllers ──────────────────────────────────────────────────────
  late final TextEditingController emailController;
  final messageController = TextEditingController();

  // ── Observable States ─────────────────────────────────────────────────────
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Pre-fill email from stored logged-in user data
    final storage = Get.find<StorageService>();
    emailController = TextEditingController(text: storage.userEmail);
    print('📧 Contact Support screen initialized');
  }

  @override
  void onClose() {
    emailController.dispose();
    messageController.dispose();
    super.onClose();
  }

  // ── Validate Form ─────────────────────────────────────────────────────────
  bool _validateForm() {
    final email = emailController.text.trim();
    final message = messageController.text.trim();

    if (email.isEmpty || !GetUtils.isEmail(email)) {
      _showErrorSnackbar(
        title: 'validation_error'.tr,
        message: 'please_enter_valid_email'.tr,
      );
      return false;
    }

    if (message.isEmpty) {
      _showErrorSnackbar(
        title: 'validation_error'.tr,
        message: 'message_required'.tr,
      );
      return false;
    }

    if (message.length < 10) {
      _showErrorSnackbar(
        title: 'validation_error'.tr,
        message: 'message_too_short'.tr,
      );
      return false;
    }

    return true;
  }

  // ── Send Message (Real API) ───────────────────────────────────────────────
  Future<void> sendMessage() async {
    if (!_validateForm()) return;

    isLoading.value = true;

    final error = await FeedbackRepository().submitFeedback(
      email: emailController.text.trim(),
      message: messageController.text.trim(),
    );

    isLoading.value = false;

    if (error != null) {
      _showErrorSnackbar(
        title: 'send_failed_title'.tr,
        message: error,
      );
      print('❌ Error sending contact message: $error');
      return;
    }

    // Success
    _showSuccessSnackbar(
      title: 'message_sent_title'.tr,
      message: 'message_sent'.tr,
    );

    messageController.clear();

    // Brief pause then go back
    await Future.delayed(const Duration(milliseconds: 500));
    Get.back();

    print('✅ Contact message sent successfully');
  }

  // ── Snackbars ─────────────────────────────────────────────────────────────
  void _showSuccessSnackbar({
    required String title,
    required String message,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.green.withValues(alpha: 0.9),
      colorText: Colors.white,
      icon: const Icon(Icons.check_circle, color: Colors.white),
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
    );
  }

  void _showErrorSnackbar({
    required String title,
    required String message,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.red.withValues(alpha: 0.9),
      colorText: Colors.white,
      icon: const Icon(Icons.error, color: Colors.white),
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
    );
  }
}
