import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/widgets/customPrimaryButton.dart';

class InfoDisclaimerDialog extends StatelessWidget {
  final String title;
  final String message;
  final String buttonText;
  final VoidCallback? onPressed;

  const InfoDisclaimerDialog({
    super.key,
    required this.title,
    required this.message,
    required this.buttonText,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1A16),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.primaryGold.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primaryGold.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Icon(
                    Icons.info_outline,
                    color: AppColors.primaryGold,
                    size: 22.sp,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGold,
                    fontFamily: 'SF Pro',
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  message,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textWhite.withValues(alpha: 0.8),
                    fontFamily: 'SF Pro',
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 22.h),
                CustomPrimaryButton(
                  text: buttonText,
                  isFilled: true,
                  fontWeight: FontWeight.w700,
                  height: 50.h,
                  onPressed: onPressed ?? () => Get.back(),
                  filledBackgroundColor: AppColors.primaryGold,
                  filledTextColor: AppColors.black,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

