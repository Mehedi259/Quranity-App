import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/app/routes/app_routes.dart';
import '../../../widgets/customPrimaryButton.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/loading_overlay.dart';
import '../../../widgets/reusable_gradient.dart';
import 'login_controller.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LoginController>();

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Obx(
            () => LoadingOverlay(
              isLoading: controller.isLoading.value,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        MediaQuery.of(context).size.height -
                        MediaQuery.of(context).padding.top -
                        MediaQuery.of(context).padding.bottom,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: 20.h),

                        // ============================================================
                        // BACK BUTTON
                        // ============================================================
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: () => Get.offAllNamed(AppRoutes.registrationScreen),
                            child: Icon(
                              Icons.arrow_back_ios_new,
                              color: AppColors.textWhite,
                              size: 20.sp,
                              weight: 600,
                            ),
                          ),
                        ),

                        SizedBox(height: 40.h),

                        // ============================================================
                        // USER ICON
                        // ============================================================
                        Container(
                          width: 60.w,
                          height: 60.h,
                          decoration: BoxDecoration(
                            color: AppColors.primaryGold,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.person_outline,
                              size: 32.sp,
                              color: AppColors.black,
                            ),
                          ),
                        ),

                        SizedBox(height: 24.h),

                        // ============================================================
                        // TITLE - "Welcome Back"
                        // ============================================================
                        Text(
                          'login_title'.tr,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26.sp,
                            fontFamily: 'SF Pro',
                            fontWeight: FontWeight.w700,
                            height: 1.54,
                            letterSpacing: -0.90,
                          ),
                        ),

                        SizedBox(height: 8.h),

                        // ============================================================
                        // SUBTITLE
                        // ============================================================
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Text(
                            'login_subtitle'.tr,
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

                        // ============================================================
                        // EMAIL FIELD
                        // ============================================================
                        CustomTextField(
                          hintText: 'email'.tr,
                          controller: controller.emailController,
                          prefixIconPath: 'email',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                        ),

                        SizedBox(height: 16.h),

                        // ============================================================
                        // PASSWORD FIELD
                        // ============================================================
                        Obx(
                          () => CustomTextField(
                            hintText: 'password'.tr,
                            controller: controller.passwordController,
                            prefixIconPath: 'lock',
                            obscureText: controller.isPasswordHidden.value,
                            keyboardType: TextInputType.visiblePassword,
                            textInputAction: TextInputAction.done,
                            suffixIcon: IconButton(
                              onPressed: controller.togglePasswordVisibility,
                              icon: Icon(
                                controller.isPasswordHidden.value
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.hintText,
                                size: 20.sp,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: 10.h),

                        // ============================================================
                        // INLINE ERROR MESSAGE
                        // ============================================================
                        Obx(() {
                          final error = controller.errorMessage.value;
                          return AnimatedSize(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            child: error.isEmpty
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: EdgeInsets.only(bottom: 10.h),
                                    child: Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14.w,
                                        vertical: 12.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red.withOpacity(0.12),
                                        borderRadius:
                                            BorderRadius.circular(12.r),
                                        border: Border.all(
                                          color: Colors.red.withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.error_outline_rounded,
                                            color: Colors.redAccent,
                                            size: 20.sp,
                                          ),
                                          SizedBox(width: 10.w),
                                          Expanded(
                                            child: Text(
                                              error,
                                              style: TextStyle(
                                                color: Colors.redAccent,
                                                fontSize: 13.sp,
                                                fontFamily: 'SF Pro',
                                                fontWeight: FontWeight.w500,
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          );
                        }),

                        // ============================================================
                        // REMEMBER ME & FORGOT PASSWORD ROW
                        // ============================================================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Remember Me Checkbox
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Obx(
                                  () => GestureDetector(
                                    onTap: controller.toggleRememberMe,
                                    child: Container(
                                      width: 15.w,
                                      height: 15.h,
                                      decoration: BoxDecoration(
                                        color: controller.isRememberMe.value
                                            ? AppColors.primaryGold
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(
                                          4.r,
                                        ),
                                        border: Border.all(
                                          color: controller.isRememberMe.value
                                              ? AppColors.primaryGold
                                              : AppColors.hintText,
                                          width: 1,
                                        ),
                                      ),
                                      child: controller.isRememberMe.value
                                          ? Center(
                                              child: Icon(
                                                Icons.check,
                                                size: 12.sp,
                                                color: AppColors.black,
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'remember_me'.tr,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.textWhite,
                                    fontFamily: 'SF Pro',
                                  ),
                                ),
                              ],
                            ),

                            // Forgot Password Link
                            GestureDetector(
                              onTap: controller.navigateToForgotPassword,
                              child: Text(
                                'forgot_password'.tr,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryGold,
                                  fontFamily: 'SF Pro',
                                ),
                              ),
                            ),
                          ],
                        ),


                        SizedBox(height: 30.h),

                        // ============================================================
                        // SIGN IN BUTTON
                        // ============================================================
                        Obx(
                          () => CustomPrimaryButton(
                            text: controller.isLoading.value
                                ? 'signing_in'.tr
                                : 'sign_in'.tr,
                            isFilled: true,
                            fontWeight: FontWeight.w700,
                            height: 56.h,
                            onPressed: controller.isLoading.value
                                ? () {}
                                : controller.signIn,
                            filledBackgroundColor: AppColors.primaryGold,
                            filledTextColor: AppColors.black,
                          ),
                        ),

                        SizedBox(height: 100.h),

                        // ============================================================
                        // DON'T HAVE ACCOUNT - SIGN UP LINK
                        // ============================================================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'dont_have_account'.tr,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w400,
                                color: AppColors.subtitle,
                                fontFamily: 'SF Pro',
                              ),
                            ),
                            GestureDetector(
                              onTap: controller.navigateToSignUp,
                              child: Text(
                                ' ${'sign_up'.tr}',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryGold,
                                  fontFamily: 'SF Pro',
                                ),
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: 30.h),
                      ],
                    ),
                  ),
                ),              // ConstrainedBox
              ),                // SingleChildScrollView
            ),                  // LoadingOverlay
          ),                    // Obx
        ),
      ),
    );
  }
}
