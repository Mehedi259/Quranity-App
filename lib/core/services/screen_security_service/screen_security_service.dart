import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../app/theme/app_colors.dart';

class ScreenSecurityService extends GetxService {
  static const _channel = MethodChannel('app/security');

  final isSecure = true.obs;

  @override
  void onInit() {
    super.onInit();
    debugPrint('🔒 [SECURITY] ScreenSecurityService initializing...');
    _listenNativeEvents();
    _enableProtectionWithRetry();
    debugPrint('🔒 [SECURITY] ScreenSecurityService initialized');
  }

  /// Enable protection with retry logic to handle method channel timing issues
  Future<void> _enableProtectionWithRetry() async {
    int attempts = 0;
    const maxAttempts = 5;
    const delays = [500, 1000, 1500, 2000, 3000]; // milliseconds
    
    while (attempts < maxAttempts) {
      try {
        debugPrint('🔒 [SECURITY] Attempt ${attempts + 1}/$maxAttempts: Calling native enableSecure...');
        final result = await _channel.invokeMethod('enableSecure');
        isSecure.value = true;
        debugPrint('✅ [SECURITY] Protection enabled successfully: $result');
        return; // Success - exit retry loop
      } catch (e) {
        attempts++;
        if (e is MissingPluginException) {
          debugPrint('⚠️ [SECURITY] Method channel not ready yet (attempt $attempts/$maxAttempts)');
          if (attempts < maxAttempts) {
            await Future.delayed(Duration(milliseconds: delays[attempts - 1]));
            continue; // Retry
          }
        }
        debugPrint('❌ [SECURITY] Enable protection failed after $attempts attempts: $e');
        break;
      }
    }
  }

  Future<void> enableProtection() async {
    try {
      debugPrint('🔒 [SECURITY] Calling native enableSecure...');
      final result = await _channel.invokeMethod('enableSecure');
      isSecure.value = true;
      debugPrint('✅ [SECURITY] Protection enabled: $result');
    } catch (e) {
      debugPrint('❌ [SECURITY] Enable protection error: $e');
    }
  }

  Future<void> disableProtection() async {
    try {
      await _channel.invokeMethod('disableSecure');
      isSecure.value = false;
    } catch (e) {
      debugPrint('Security error: $e');
    }
  }

  void _listenNativeEvents() {
    _channel.setMethodCallHandler((call) async {
      debugPrint('📞 [SECURITY] Received method call: ${call.method}');
      
      switch (call.method) {
        case 'onScreenshotDetected':
          debugPrint('⚠️ [SECURITY] Screenshot detected - showing snackbar');
          
          // Use WidgetsBinding to ensure we're on the right frame
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Get.context != null) {
              Get.rawSnackbar(
                duration: const Duration(seconds: 4),
                margin: const EdgeInsets.all(16),
                borderRadius: 12,
                snackPosition: SnackPosition.TOP,
                backgroundColor: AppColors.backgroundDark,
                padding: EdgeInsets.zero,
                messageText: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warningYellow.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Icon
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.warningYellow.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          color: AppColors.warningYellow,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'security_screenshot_detected_title'.tr,
                              style: const TextStyle(
                                color: AppColors.textWhite,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'security_screenshot_detected_message'.tr,
                              style: TextStyle(
                                color: AppColors.textGray.withOpacity(0.9),
                                fontSize: 13,
                                height: 1.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Close button
                      GestureDetector(
                        onTap: () => Get.closeCurrentSnackbar(),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.textGray.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            color: AppColors.textGray.withOpacity(0.8),
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
              debugPrint('✅ [SECURITY] Screenshot snackbar shown');
            } else {
              debugPrint('❌ [SECURITY] Get.context is null - cannot show snackbar');
            }
          });
          break;
          
        case 'onScreenCaptureDetected':
          final isRecording = call.arguments == true;
          debugPrint('🎥 [SECURITY] Screen capture detected: recording=$isRecording');
          
          if (isRecording) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Get.context != null) {
                Get.rawSnackbar(
                  duration: const Duration(seconds: 5),
                  margin: const EdgeInsets.all(16),
                  borderRadius: 12,
                  snackPosition: SnackPosition.TOP,
                  backgroundColor: AppColors.backgroundDark,
                  padding: EdgeInsets.zero,
                  messageText: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.errorRed.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Icon
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.errorRed.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.videocam_off_rounded,
                            color: AppColors.errorRed,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Content
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'security_recording_blocked_title'.tr,
                                style: const TextStyle(
                                  color: AppColors.textWhite,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'security_recording_blocked_message'.tr,
                                style: TextStyle(
                                  color: AppColors.textGray.withOpacity(0.9),
                                  fontSize: 13,
                                  height: 1.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Close button
                        GestureDetector(
                          onTap: () => Get.closeCurrentSnackbar(),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.textGray.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              color: AppColors.textGray.withOpacity(0.8),
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
            });
            debugPrint('⚠️ [SECURITY] Screen recording started - content blocked');
          } else {
            debugPrint('✅ [SECURITY] Screen recording stopped - content visible');
          }
          break;
      }
    });
  }
}