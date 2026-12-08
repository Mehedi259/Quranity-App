import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/widgets/reusable_gradient.dart';
import 'package:quranity/app/theme/app_colors.dart';

class UserDataDeletionScreen extends StatelessWidget {
  const UserDataDeletionScreen({super.key});

  /// Returns translation if found, otherwise returns the fallback
  String _t(String key, String fallback) {
    final result = key.tr;
    return (result == key) ? fallback : result;
  }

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
                      Text(
                        _t('udd_last_updated', 'LAST UPDATED: FEBRUARY 25, 2026'),
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary.withValues(alpha: 0.5),
                          letterSpacing: 1.2,
                          fontFamily: 'SF Pro',
                        ),
                      ),

                      SizedBox(height: 28.h),

                      // ── Section 1 ──
                      _buildSectionTitle(_t('udd_section_1_title', '1. How to Request Deletion')),
                      SizedBox(height: 12.h),
                      _buildInfoBox(
                        icon: Icons.phone_android_outlined,
                        title: _t('udd_s1_item1_title', 'In-App Method'),
                        content: _t('udd_s1_item1_content', 'Log into your Quranity account, navigate to Settings, and select "Delete Account".'),
                      ),
                      SizedBox(height: 10.h),
                      _buildInfoBox(
                        icon: Icons.email_outlined,
                        title: _t('udd_s1_item2_title', 'Direct Email'),
                        content: _t('udd_s1_item2_content', 'Send a request to support@quranity.app with the subject line "Facebook Data Deletion Request".'),
                      ),

                      SizedBox(height: 24.h),

                      // ── Section 2 ──
                      _buildSectionTitle(_t('udd_section_2_title', '2. Meta Callback Support')),
                      SizedBox(height: 12.h),
                      _buildQuoteBox(_t('udd_s2_quote', 'If you initiate deletion directly through Facebook, Facebook may send us a data deletion callback notification.')),
                      SizedBox(height: 10.h),
                      _buildTagBox(
                        icon: Icons.check_circle_outline,
                        label: _t('udd_s2_tag', 'Automated Processing Enabled'),
                        color: AppColors.successGreen,
                      ),

                      SizedBox(height: 24.h),

                      // ── Section 3 ──
                      _buildSectionTitle(_t('udd_section_3_title', '3. Processing & Retention')),
                      SizedBox(height: 12.h),
                      _buildNumberedBox(
                        number: '01',
                        content: _t('udd_s3_item1', 'Upon verification of your identity, your data will be deleted from active systems within 30 days.'),
                      ),
                      SizedBox(height: 10.h),
                      _buildNumberedBox(
                        number: '02',
                        content: _t('udd_s3_item2', 'Certain records may remain temporarily in secure backups for legal or security purposes.'),
                      ),

                      SizedBox(height: 24.h),

                      // ── Section 4 ──
                      _buildSectionTitle(_t('udd_section_4_title', '4. Privacy Commitment')),
                      SizedBox(height: 12.h),
                      Padding(
                        padding: EdgeInsets.only(bottom: 14.h),
                        child: Text(
                          _t('udd_s4_subtitle', 'As an Islamic educational platform, Quranity treats your data as a trust (Amanah). We collect only what is necessary to provide spiritual services.'),
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textPrimary.withValues(alpha: 0.8),
                            height: 1.6,
                            fontFamily: 'SF Pro',
                          ),
                        ),
                      ),
                      _buildCommitmentBox(Icons.block_outlined, _t('udd_s4_item1', 'No profiling or targeted ads')),
                      SizedBox(height: 8.h),
                      _buildCommitmentBox(Icons.handshake_outlined, _t('udd_s4_item2', 'No data sales to third parties')),
                      SizedBox(height: 8.h),
                      _buildCommitmentBox(Icons.lock_outlined, _t('udd_s4_item3', 'Encrypted data transmission')),
                      SizedBox(height: 8.h),
                      _buildCommitmentBox(Icons.visibility_outlined, _t('udd_s4_item4', 'Transparent handling protocols')),

                      SizedBox(height: 36.h),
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
                child: Icon(Icons.arrow_back_ios_new, color: AppColors.iconWhite, size: 18.sp),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                _t('udd_screen_title', 'User Data Deletion'),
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        fontFamily: 'SF Pro',
      ),
    );
  }

  Widget _buildInfoBox({required IconData icon, required String title, required String content}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.borderDark, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38.w,
            height: 38.h,
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primaryGold, size: 18.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFamily: 'SF Pro',
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  content,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textPrimary.withValues(alpha: 0.75),
                    height: 1.55,
                    fontFamily: 'SF Pro',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuoteBox(String quote) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3.w,
            height: 52.h,
            decoration: BoxDecoration(
              color: AppColors.primaryGold,
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              quote,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w400,
                color: AppColors.textPrimary.withValues(alpha: 0.8),
                height: 1.6,
                fontStyle: FontStyle.italic,
                fontFamily: 'SF Pro',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagBox({required IconData icon, required String label, required Color color}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18.sp),
          SizedBox(width: 10.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: color,
              fontFamily: 'SF Pro',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberedBox({required String number, required String content}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.borderDark, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.w,
            height: 36.h,
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGold,
                  fontFamily: 'SF Pro',
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              content,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w400,
                color: AppColors.textPrimary.withValues(alpha: 0.8),
                height: 1.6,
                fontFamily: 'SF Pro',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommitmentBox(IconData icon, String label) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.borderDark, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 34.w,
            height: 34.h,
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primaryGold, size: 16.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                fontFamily: 'SF Pro',
              ),
            ),
          ),
          Icon(
            Icons.check_circle,
            color: AppColors.primaryGold.withValues(alpha: 0.6),
            size: 16.sp,
          ),
        ],
      ),
    );
  }
}

