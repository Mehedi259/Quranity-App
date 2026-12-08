import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/localization/language_controller.dart';
import 'package:quranity/widgets/customPrimaryButton.dart';

class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen> {
  final LanguageController languageController = Get.find<LanguageController>();

  @override
  Widget build(BuildContext context) {
    // Initialize ScreenUtil for responsive design
    ScreenUtil.init(context, designSize: const Size(375, 812));

    return Scaffold(
      body: Stack(
        children: [
          // Background Image - Epic parting sea scene
          Positioned.fill(
            child: Image.asset(
              'assets/images/04_Mp4__2520video.gif', // Replace with your image path
              fit: BoxFit.cover,
            ),
          ),

          // Main Content
          SafeArea(
            child: Column(
              children: [
                // Language Dropdown at Top
                _buildLanguageDropdown(),

                // Flexible spacer to push content to center
                Expanded(
                  flex: 1,
                  child: Container(),
                ),

                // Logo and Welcome Text
                _buildCenterContent(),

                // Flexible spacer with less flex
                Expanded(
                  flex: 3,
                  child: Container(),
                ),

                // Get Started Button at Bottom
                _buildGetStartedButton(),

                SizedBox(height: 40.h),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ============================================================================
  /// LANGUAGE DROPDOWN
  /// ============================================================================
  Widget _buildLanguageDropdown() {
    return Padding(
      padding: EdgeInsets.only(top: 16.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Obx(() => DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: languageController.getCurrentLanguageName(),
            icon: Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white,
              size: 20.sp,
            ),
            dropdownColor: const Color(0xFF2A2A2A),
            style: TextStyle(
              color: Colors.white,
              fontSize: 16.sp,
              fontWeight: FontWeight.w400,
              fontFamily: 'SF Pro',
            ),
            items: languageController.languages.keys.map((String language) {
              return DropdownMenuItem<String>(
                value: language,
                child: Text(language),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                languageController.changeLanguage(newValue);
              }
            },
          ),
        )),
      ),
    );
  }

  /// ============================================================================
  /// CENTER CONTENT - Logo & Welcome Text
  /// ============================================================================
  Widget _buildCenterContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Quranity Logo
        _buildLogo(),

        SizedBox(height: 10.h),

        // "Welcome to" Text
        Text(
          'welcome_to'.tr,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'SF Pro',
            letterSpacing: 0,
          ),
        ),

        // "Quranity" Text - Large bold title
        Text(
          'app_name'.tr,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.black,
            fontSize: 48.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'SF Pro',
            letterSpacing: -1,
            height: 1,
          ),
        ),
      ],
    );
  }

  /// ============================================================================
  /// LOGO - Placeholder for your logo
  /// ============================================================================
  Widget _buildLogo() {
    return Container(
      width: 140.w,
      height: 140.h,
      // Placeholder container for alignment
      alignment: Alignment.center,
      child: Image.asset(
        'assets/images/logo_trans.png',
        width: 100.w,
        height: 100.h,
        fit: BoxFit.contain,
        color: Colors.black, // Tint the image black to match design
      ),
    );
  }

  /// ============================================================================
  /// GET STARTED BUTTON
  /// ============================================================================
  Widget _buildGetStartedButton() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40.w),
      child: CustomPrimaryButton(
        text: 'get_started'.tr,
        isFilled: true,
        fontWeight: FontWeight.w600,
        fontSize: 18.sp,
        height: 56.h,
        borderRadius: 28,
        filledBackgroundColor: AppColors.buttonColor,
        filledTextColor: AppColors.black,
        onPressed: () {
          // Navigate to Onboarding Screen
          Get.offAllNamed(AppRoutes.onboarding);
        },
      ),
    );
  }
}
