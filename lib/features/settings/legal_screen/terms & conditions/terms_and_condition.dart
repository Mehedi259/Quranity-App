import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/widgets/reusable_gradient.dart';
import 'package:quranity/app/theme/app_colors.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: GradientBackground(
        useRadialGradient: true,
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 24.h),

                      // Last Updated
                      _buildLastUpdated(),


                      SizedBox(height: 24.h),

                      // Section 1
                      _buildSection(
                        title: 'terms_section_1_title'.tr,
                        content: 'terms_section_1_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 2
                      _buildSection(
                        title: 'terms_section_2_title'.tr,
                        content: 'terms_section_2_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 3
                      _buildSection(
                        title: 'terms_section_3_title'.tr,
                        content: 'terms_section_3_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 4
                      _buildSection(
                        title: 'terms_section_4_title'.tr,
                        content: 'terms_section_4_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 5
                      _buildSection(
                        title: 'terms_section_5_title'.tr,
                        content: 'terms_section_5_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 6
                      _buildSection(
                        title: 'terms_section_6_title'.tr,
                        content: 'terms_section_6_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 7
                      _buildSection(
                        title: 'terms_section_7_title'.tr,
                        content: 'terms_section_7_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 8
                      _buildSection(
                        title: 'terms_section_8_title'.tr,
                        content: 'terms_section_8_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 9
                      _buildSection(
                        title: 'terms_section_9_title'.tr,
                        content: 'terms_section_9_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 10
                      _buildSection(
                        title: 'terms_section_10_title'.tr,
                        content: 'terms_section_10_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 11
                      _buildSection(
                        title: 'terms_section_11_title'.tr,
                        content: 'terms_section_11_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 12 — Subscription & Payment
                      _buildSection(
                        title: 'terms_section_12_title'.tr,
                        content: 'terms_section_12_content'.tr,
                      ),
                      SizedBox(height: 20.h),

                      // Section 13 — Contact Us
                      _buildSection(
                        title: 'terms_section_13_title'.tr,
                        content: 'terms_section_13_content'.tr,
                      ),

                      SizedBox(height: 32.h),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              width: 40.w,
              height: 40.h,
              decoration: BoxDecoration(
                color: AppColors.cardDark,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_back_ios_new,
                  color: AppColors.iconWhite,
                  size: 18.sp,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                'terms_screen_title'.tr,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontFamily: 'SF Pro',
                ),
              ),
            ),
          ),
          SizedBox(width: 40.w),
        ],
      ),
    );
  }

  Widget _buildLastUpdated() {
    return Text(
      'terms_last_updated'.tr,
      style: TextStyle(
        fontSize: 11.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary.withValues(alpha: 0.5),
        letterSpacing: 1.2,
        fontFamily: 'SF Pro',
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required String content,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'SF Pro',
          ),
        ),
        SizedBox(height: 12.h),
        Text(
          content,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            color: AppColors.textPrimary.withValues(alpha: 0.8),
            height: 1.6,
            fontFamily: 'SF Pro',
          ),
        ),
      ],
    );
  }
}
