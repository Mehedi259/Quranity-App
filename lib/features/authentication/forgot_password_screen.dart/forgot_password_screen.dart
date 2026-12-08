import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/features/authentication/forgot_password_screen.dart/forgot_password_controller.dart';
import '../../../widgets/customPrimaryButton.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/loading_overlay.dart';
import '../../../widgets/reusable_gradient.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ Use Get.find — binding already registered this controller
    final controller = Get.find<ForgotPasswordController>();

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: GradientBackground(
        child: SafeArea(
          child: Obx(
            () => LoadingOverlay(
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

                // Back Button
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: controller.navigateToSignIn,
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      color: AppColors.textWhite,
                      size: 20.sp,
                      weight: 600,
                    ),
                  ),
                ),

                SizedBox(height: 40.h),

                // Reset Icon
                Container(
                  width: 60.w,
                  height: 60.h,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.refresh_rounded,
                      size: 32.sp,
                      color: AppColors.black,
                      weight: 600,
                    ),
                  ),
                ),

                SizedBox(height: 24.h),

                // Title
                Text(
                  'forgot_password_title'.tr,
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

                // Subtitle
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Text(
                    'forgot_password_subtitle'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: 'SF Pro',
                      fontWeight: FontWeight.w400,
                      color: AppColors.subtitle,
                      height: 1.43,
                    ),
                  ),
                ),

                SizedBox(height: 40.h),

                // Email Field
                CustomTextField(
                  hintText: 'email_address_hint'.tr,
                  controller: controller.emailController,
                  prefixIconPath: 'email',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                ),

                SizedBox(height: 60.h),

                // Send Button
                Obx(() => CustomPrimaryButton(
                  text: controller.isLoading.value
                      ? 'sending_link'.tr
                      : 'send_reset_link'.tr,
                  isFilled: true,
                  fontWeight: FontWeight.w700,
                  height: 56.h,
                  onPressed: controller.isLoading.value
                      ? () {}
                      : controller.sendResetLink,
                  filledBackgroundColor: AppColors.primaryGold,
                  filledTextColor: AppColors.black,
                )),

                SizedBox(height: 16.h),

                // Back to Sign In
                GestureDetector(
                  onTap: controller.navigateToSignIn,
                  child: Text(
                    'back_to_sign_in'.tr,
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
                  ),       // Padding
                ),         // ConstrainedBox
              ),           // SingleChildScrollView
            ),             // LoadingOverlay
          ),               // Obx
        ),
      ),
    );
  }
}