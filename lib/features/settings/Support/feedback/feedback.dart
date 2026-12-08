import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../data/repositories/feedback_repository.dart';

class FeedbackDialog {
  static void show() {
    // ── Pre-fill email from StorageService (logged-in user) ─────────────────
    final storage = Get.find<StorageService>();
    final emailController =
        TextEditingController(text: storage.userEmail);
    final feedbackController = TextEditingController();

    final isLoading = false.obs;
    final characterCount = 0.obs;

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: const Color(0xFF4A4A4A),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Lightbulb Icon ────────────────────────────────────────
                Container(
                  width: 60.w,
                  height: 60.h,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lightbulb_outline,
                    color: AppColors.primaryGold,
                    size: 30.sp,
                  ),
                ),

                SizedBox(height: 16.h),

                // ── Title ─────────────────────────────────────────────────
                Text(
                  'feedback_title'.tr,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFamily: 'SF Pro',
                  ),
                  textAlign: TextAlign.center,
                ),

                SizedBox(height: 8.h),

                // ── Subtitle ──────────────────────────────────────────────
                Text(
                  'feedback_subtitle'.tr,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.7),
                    fontFamily: 'SF Pro',
                  ),
                  textAlign: TextAlign.center,
                ),

                SizedBox(height: 20.h),

                // ── Email Field ───────────────────────────────────────────
                _buildLabel('your_email'.tr),
                SizedBox(height: 6.h),
                Container(
                  height: 48.h,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.white,
                      fontFamily: 'SF Pro',
                    ),
                    decoration: InputDecoration(
                      hintText: 'email_hint'.tr,
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.white.withValues(alpha: 0.4),
                        fontFamily: 'SF Pro',
                      ),
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: 20.sp,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 12.h, horizontal: 12.w),
                    ),
                  ),
                ),

                SizedBox(height: 14.h),

                // ── Message Field ─────────────────────────────────────────
                _buildLabel('your_message'.tr),
                SizedBox(height: 6.h),
                Container(
                  height: 110.h,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: TextField(
                    controller: feedbackController,
                    maxLength: 500,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.white,
                      fontFamily: 'SF Pro',
                    ),
                    decoration: InputDecoration(
                      hintText: 'feedback_hint'.tr,
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.white.withValues(alpha: 0.4),
                        fontFamily: 'SF Pro',
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.all(12.w),
                      counterText: '', // Hide default counter
                    ),
                    onChanged: (value) {
                      characterCount.value = value.length;
                    },
                  ),
                ),

                // ── Character Count ───────────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(top: 4.h, right: 4.w),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Obx(() => Text(
                          '${characterCount.value}/500',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.white.withValues(alpha: 0.4),
                            fontFamily: 'SF Pro',
                          ),
                        )),
                  ),
                ),

                SizedBox(height: 16.h),

                // ── Submit Button ─────────────────────────────────────────
                Obx(() => SizedBox(
                      width: double.infinity,
                      height: 50.h,
                      child: ElevatedButton(
                        onPressed: isLoading.value
                            ? null
                            : () async {
                                final email = emailController.text.trim();
                                final message = feedbackController.text.trim();

                                // Validate email
                                if (email.isEmpty ||
                                    !GetUtils.isEmail(email)) {
                                  Get.snackbar(
                                    'validation_error'.tr,
                                    'please_enter_valid_email'.tr,
                                    backgroundColor:
                                        Colors.red.withValues(alpha: 0.9),
                                    colorText: Colors.white,
                                    icon: const Icon(Icons.error_outline,
                                        color: Colors.white),
                                    snackPosition: SnackPosition.TOP,
                                    margin: const EdgeInsets.all(16),
                                    borderRadius: 12,
                                  );
                                  return;
                                }

                                // Validate message
                                if (message.isEmpty) {
                                  Get.snackbar(
                                    'validation_error'.tr,
                                    'please_enter_feedback'.tr,
                                    backgroundColor:
                                        Colors.red.withValues(alpha: 0.9),
                                    colorText: Colors.white,
                                    snackPosition: SnackPosition.TOP,
                                    margin: const EdgeInsets.all(16),
                                    borderRadius: 12,
                                  );
                                  return;
                                }

                                isLoading.value = true;

                                // ── Real API call ─────────────────────────
                                final error = await FeedbackRepository()
                                    .submitFeedback(
                                  email: email,
                                  message: message,
                                );

                                isLoading.value = false;

                                if (error != null) {
                                  // Keep dialog open — let user retry
                                  Get.snackbar(
                                    'error'.tr,
                                    error,
                                    backgroundColor:
                                        Colors.red.withValues(alpha: 0.9),
                                    colorText: Colors.white,
                                    icon: const Icon(Icons.error_outline,
                                        color: Colors.white),
                                    snackPosition: SnackPosition.TOP,
                                    margin: const EdgeInsets.all(16),
                                    borderRadius: 12,
                                  );
                                  return;
                                }

                                Get.back();

                                Get.snackbar(
                                  'thank_you'.tr,
                                  'feedback_submitted'.tr,
                                  backgroundColor:
                                      Colors.green.withValues(alpha: 0.9),
                                  colorText: Colors.white,
                                  icon: const Icon(Icons.check_circle,
                                      color: Colors.white),
                                  snackPosition: SnackPosition.TOP,
                                  margin: const EdgeInsets.all(16),
                                  borderRadius: 12,
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGold,
                          disabledBackgroundColor:
                              AppColors.primaryGold.withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          elevation: 0,
                        ),
                        child: isLoading.value
                            ? SizedBox(
                                width: 24.w,
                                height: 24.h,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.black),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.send,
                                    color: Colors.black,
                                    size: 18.sp,
                                  ),
                                  SizedBox(width: 8.w),
                                  Text(
                                    'submit_feedback'.tr,
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black,
                                      fontFamily: 'SF Pro',
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    )),

                SizedBox(height: 12.h),

                // ── Maybe Later ───────────────────────────────────────────
                TextButton(
                  onPressed: () => Get.back(),
                  child: Text(
                    'maybe_later'.tr,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.6),
                      fontFamily: 'SF Pro',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helper: section label ────────────────────────────────────────────────
  static Widget _buildLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.6),
          fontFamily: 'SF Pro',
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}