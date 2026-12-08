import 'package:get/get.dart';
import 'package:quranity/widgets/custom_otp/generic_otp_screen.dart';
import 'package:quranity/widgets/custom_otp/generic_otp_controller.dart';

class OTPHelper {
  // ─── After Registration: verify email OTP ───────────────────────────────
  static void navigateToEmailVerification(String email) {
    Future.delayed(const Duration(milliseconds: 100), () {
      Get.to(
        () => GenericOTPScreen(
          title:          'verify_email_title'.tr,
          subtitle1:      'otp_sent_to'.tr,
          subtitle2:      '.',
          instruction:    'enter_6_digit_code_instruction'.tr,
          buttonText:     'verify_create_account'.tr,
          backButtonText: 'back_to_sign_up'.tr,
        ),
        binding: BindingsBuilder(() {
          Get.delete<GenericOTPController>(force: true);
          Get.put(
            GenericOTPController(
              otpType:    OTPType.emailVerification,
              identifier: email,
            ),
            permanent: false,
          );
        }),
        transition:         Transition.rightToLeft,
        duration: const Duration(milliseconds: 300),
      );
    });
  }

  // ─── After Forgot Password: verify OTP ──────────────────────────────────
  static void navigateToForgotPasswordOTP(String email) {
    Future.delayed(const Duration(milliseconds: 100), () {
      Get.to(
        () => GenericOTPScreen(
          title:          'verify_code_title'.tr,
          subtitle1:      'otp_sent_to'.tr,
          subtitle2:      '.',
          instruction:    'enter_otp_to_reset'.tr,
          buttonText:     'verify_code'.tr,
          backButtonText: 'back_to_forgot_password'.tr,
        ),
        binding: BindingsBuilder(() {
          Get.delete<GenericOTPController>(force: true);
          Get.put(
            GenericOTPController(
              otpType:    OTPType.forgotPassword,
              identifier: email,
            ),
            permanent: false,
          );
        }),
        transition:         Transition.rightToLeft,
        duration: const Duration(milliseconds: 300),
      );
    });
  }

  // ─── Phone Verification ─────────────────────────────────────────────────
  static void navigateToPhoneVerification(String phone) {
    Future.delayed(const Duration(milliseconds: 100), () {
      Get.to(
        () => GenericOTPScreen(
          title:          'verify_phone_title'.tr,
          subtitle1:      'otp_sent_to'.tr,
          subtitle2:      '.',
          instruction:    'enter_6_digit_code_instruction'.tr,
          buttonText:     'verify_phone'.tr,
          backButtonText: 'back'.tr,
        ),
        binding: BindingsBuilder(() {
          Get.delete<GenericOTPController>(force: true);
          Get.put(
            GenericOTPController(
              otpType:    OTPType.phoneVerification,
              identifier: phone,
            ),
            permanent: false,
          );
        }),
        transition:         Transition.rightToLeft,
        duration: const Duration(milliseconds: 300),
      );
    });
  }
}