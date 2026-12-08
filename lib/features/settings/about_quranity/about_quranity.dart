import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/widgets/reusable_gradient.dart';
import 'package:quranity/app/theme/app_colors.dart';


class AboutQuranityScreen extends StatelessWidget {
  const AboutQuranityScreen({super.key});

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

                      // Intro paragraphs (no title — sets the tone)
                      _buildParagraph('about_intro_para_1'.tr),
                      SizedBox(height: 16.h),
                      _buildParagraph('about_intro_para_2'.tr),

                      SizedBox(height: 28.h),

                      // Section 1: Storytelling
                      _buildSection(
                        title: 'about_section_1_title'.tr,
                        content: 'about_section_1_content'.tr,
                      ),

                      SizedBox(height: 24.h),

                      // Section 2: Educational use only
                      _buildSection(
                        title: 'about_section_2_title'.tr,
                        content: 'about_section_2_content'.tr,
                      ),

                      SizedBox(height: 24.h),

                      // Section 3: Mission
                      _buildSection(
                        title: 'about_section_3_title'.tr,
                        content: 'about_section_3_content'.tr,
                      ),

                      SizedBox(height: 24.h),

                      // Section 4: Designed with intention (with bullets)
                      _buildBulletSection(
                        title: 'about_section_4_title'.tr,
                        bullets: [
                          'about_section_4_bullet_1'.tr,
                          'about_section_4_bullet_2'.tr,
                          'about_section_4_bullet_3'.tr,
                          'about_section_4_bullet_4'.tr,
                        ],
                      ),

                      SizedBox(height: 24.h),

                      // Outro paragraph
                      _buildParagraph('about_outro_para'.tr),

                      SizedBox(height: 28.h),

                      // Thanks (centered, emphasized)
                      _buildThanks('about_thanks'.tr),

                      SizedBox(height: 12.h),

                      // Signature (end-aligned, dimmer)
                      _buildSignature('about_signature'.tr),

                      SizedBox(height: 40.h),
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

  /// ============================================================================
  /// APP BAR
  /// ============================================================================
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
                'about_quranity_screen_title'.tr,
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

  /// ============================================================================
  /// PLAIN PARAGRAPH (no title)
  /// ============================================================================
  Widget _buildParagraph(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary.withValues(alpha: 0.8),
        height: 1.6,
        fontFamily: 'SF Pro',
      ),
    );
  }

  /// ============================================================================
  /// SECTION (title + content)
  /// ============================================================================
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
            height: 1.4,
          ),
        ),
        SizedBox(height: 10.h),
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

  /// ============================================================================
  /// BULLET SECTION (title + bulleted list)
  /// ============================================================================
  Widget _buildBulletSection({
    required String title,
    required List<String> bullets,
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
            height: 1.4,
          ),
        ),
        SizedBox(height: 14.h),
        ...bullets.map(
          (b) => Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 7.h),
                  child: Container(
                    width: 5.w,
                    height: 5.w,
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    b,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textPrimary.withValues(alpha: 0.8),
                      height: 1.5,
                      fontFamily: 'SF Pro',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// ============================================================================
  /// THANKS (centered, slightly emphasized)
  /// ============================================================================
  Widget _buildThanks(String text) {
    return Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 15.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary.withValues(alpha: 0.9),
          height: 1.5,
          fontFamily: 'SF Pro',
        ),
      ),
    );
  }

  /// ============================================================================
  /// SIGNATURE (left-aligned, italic, dimmer)
  /// ============================================================================
  Widget _buildSignature(String text) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary.withValues(alpha: 0.6),
          fontStyle: FontStyle.italic,
          fontFamily: 'SF Pro',
        ),
      ),
    );
  }
}
