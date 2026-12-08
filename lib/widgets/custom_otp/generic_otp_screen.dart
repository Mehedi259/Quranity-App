import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/constants/app_assets.dart';
import 'package:quranity/widgets/custom_otp/generic_otp_controller.dart';
import '../customPrimaryButton.dart';
import '../loading_overlay.dart';
import '../reusable_gradient.dart';

class GenericOTPScreen extends GetView<GenericOTPController> {
  final String title;
  final String subtitle1;
  final String subtitle2;
  final String instruction;
  final String buttonText;
  final String backButtonText;

  const GenericOTPScreen({
    super.key,
    required this.title,
    required this.subtitle1,
    required this.subtitle2,
    required this.instruction,
    required this.buttonText,
    required this.backButtonText,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        body: GradientBackground(
          child: SafeArea(
            child: Obx(() => LoadingOverlay(
              isLoading: controller.isLoading.value,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height -
                        MediaQuery.of(context).padding.top -
                        MediaQuery.of(context).padding.bottom,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: 20.h),

                        // ── Back Button ──────────────────────────────────
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: controller.backToPrevious,
                            child: Icon(
                              Icons.arrow_back_ios_new,
                              color: AppColors.textWhite,
                              size: 20.sp,
                            ),
                          ),
                        ),

                        SizedBox(height: 60.h),

                        // ── Icon ─────────────────────────────────────────
                        Container(
                          width: 60.w,
                          height: 60.h,
                          decoration: BoxDecoration(
                            color: AppColors.primaryGold,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Center(
                            child: SvgPicture.asset(AppAssets.verifyIcon),
                          ),
                        ),

                        SizedBox(height: 24.h),

                        // ── Title ────────────────────────────────────────
                        Text(
                          title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26.sp,
                            fontFamily: 'SF Pro',
                            fontWeight: FontWeight.w700,
                            height: 1.54,
                            letterSpacing: -0.90,
                          ),
                        ),

                        SizedBox(height: 12.h),

                        // ── Subtitle ─────────────────────────────────────
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Obx(() => RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: 'SF Pro',
                                fontWeight: FontWeight.w400,
                                color: AppColors.subtitle,
                                height: 1.43,
                              ),
                              children: [
                                TextSpan(text: subtitle1),
                                TextSpan(
                                  text: controller.maskedIdentifier.value,
                                  style: TextStyle(
                                    color: AppColors.textWhite,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(text: subtitle2),
                              ],
                            ),
                          )),
                        ),

                        SizedBox(height: 8.h),

                        // ── Instruction ──────────────────────────────────
                        Text(
                          instruction,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: 'SF Pro',
                            fontWeight: FontWeight.w400,
                            color: AppColors.subtitle,
                            height: 1.43,
                          ),
                        ),

                        SizedBox(height: 26.h),

                        // ── OTP Input (6 digits) ─────────────────────────
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 1.w),
                          child: PinCodeTextField(
                            appContext: context,
                            length: 6,
                            controller: controller.otpController,
                            animationType: AnimationType.fade,
                            animationDuration: const Duration(milliseconds: 300),
                            pinTheme: PinTheme(
                              shape: PinCodeFieldShape.box,
                              borderRadius: BorderRadius.circular(12.r),
                              fieldHeight: 57.h,
                              fieldWidth: 48.w,
                              activeFillColor: AppColors.cardDark,
                              activeColor: AppColors.primaryGold,
                              selectedFillColor: AppColors.cardDark,
                              selectedColor: AppColors.primaryGold,
                              inactiveFillColor: AppColors.cardDark,
                              inactiveColor: AppColors.iconBackground,
                              errorBorderColor: Colors.red,
                            ),
                            cursorColor: AppColors.primaryGold,
                            enableActiveFill: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textStyle: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textWhite,
                              fontFamily: 'SF Pro',
                            ),
                            onCompleted: (code) => controller.verifyOTP(code),
                            onChanged:  (value) => controller.otpCode.value = value,
                          ),
                        ),

                        SizedBox(height: 20.h),

                        // ── Resend Code ──────────────────────────────────
                        Obx(() => Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'didnt_receive_code'.tr,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w400,
                                color: AppColors.subtitle,
                                fontFamily: 'SF Pro',
                              ),
                            ),
                            GestureDetector(
                              onTap: controller.canResend.value
                                  ? controller.resendOTP
                                  : null,
                              child: Text(
                                controller.canResend.value
                                    ? ' ${'resend'.tr}'
                                    : '  ${'resend_timer'.tr.replaceAll('{}', '${controller.resendTimer.value}')}',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: controller.canResend.value
                                      ? AppColors.primaryGold
                                      : AppColors.hintText,
                                  fontFamily: 'SF Pro',
                                ),
                              ),
                            ),
                          ],
                        )),

                        SizedBox(height: 250.h),

                        // ── Verify Button ────────────────────────────────
                        Obx(() {
                          final ready = controller.otpCode.value.length == 6 &&
                              !controller.isLoading.value;
                          return CustomPrimaryButton(
                            text: controller.isLoading.value
                                ? 'verifying'.tr
                                : buttonText,
                            isFilled: true,
                            fontWeight: FontWeight.w700,
                            height: 56.h,
                            onPressed: ready
                                ? () => controller.verifyOTP(controller.otpCode.value)
                                : null,
                            filledBackgroundColor: ready
                                ? AppColors.primaryGold
                                : AppColors.iconBackground,
                            filledTextColor: ready
                                ? AppColors.black
                                : AppColors.hintText,
                          );
                        }),

                        SizedBox(height: 16.h),

                        // ── Back text link ───────────────────────────────
                        GestureDetector(
                          onTap: controller.backToPrevious,
                          child: Text(
                            backButtonText,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w400,
                              color: AppColors.subtitle,
                              fontFamily: 'SF Pro',
                            ),
                          ),
                        ),

                        SizedBox(height: 30.h),
                      ],
                    ),
                  ),
                ),
              ),
            )),
          ),
        ),
      ),
    );
  }
}

