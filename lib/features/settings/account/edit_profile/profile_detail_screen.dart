import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/network/api_constants.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:quranity/widgets/reusable_gradient.dart';

class ProfileDetailScreen extends StatelessWidget {
  const ProfileDetailScreen({super.key});

  // Stable cache version — only changes when picture URL changes
  static int _cacheVersion = 0;
  static String _lastPicUrl = '';

  String _resolveUrl(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    String absUrl;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      absUrl = raw;
    } else {
      final base = ApiConstants.baseUrl.endsWith('/')
          ? ApiConstants.baseUrl.substring(0, ApiConstants.baseUrl.length - 1)
          : ApiConstants.baseUrl;
      absUrl = '$base$raw';
    }
    // Strip stale ?v= param then append stable cache version
    final uri = Uri.tryParse(absUrl);
    if (uri == null) return absUrl;
    final clean = uri.replace(queryParameters: {}).toString();
    final cleanNoQ = clean.endsWith('?') ? clean.substring(0, clean.length - 1) : clean;

    // Only increment cache version when picture URL actually changes
    if (_lastPicUrl.isNotEmpty && cleanNoQ != _lastPicUrl) {
      _cacheVersion++;
    }
    _lastPicUrl = cleanNoQ;

    return '$cleanNoQ?v=$_cacheVersion';
  }

  @override
  Widget build(BuildContext context) {
    final authService = Get.find<AuthService>();

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: GradientBackground(
        child: SafeArea(
          child: Obx(() {
            final user   = authService.currentUser.value;
            final picUrl = _resolveUrl(user?.profilePicture);
            final name   = user?.fullName ?? '';
            final email  = user?.email    ?? '';

            return Column(
              children: [
                // ── App Bar ─────────────────────────────────────────────
                Padding(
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
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            color: AppColors.iconWhite,
                            size: 16.sp,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'profile'.tr,
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              fontFamily: 'SF Pro',
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Get.toNamed(AppRoutes.editProfileScreen),
                        child: Container(
                          width: 40.w,
                          height: 40.h,
                          decoration: BoxDecoration(
                            color: AppColors.primaryGold.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryGold.withValues(alpha: 0.4),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.edit_outlined,
                            color: AppColors.primaryGold,
                            size: 16.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Body ────────────────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Column(
                        children: [
                          SizedBox(height: 20.h),

                          // ── Avatar ──────────────────────────────────
                          Center(
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                Container(
                                  width: 110.w,
                                  height: 110.w,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.primaryGold,
                                        AppColors.primaryGoldDark,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryGold
                                            .withValues(alpha: 0.35),
                                        blurRadius: 20,
                                        spreadRadius: 2,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: picUrl.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: picUrl,
                                            fit: BoxFit.cover,
                                            placeholder: (_, __) => Center(
                                              child: SizedBox(
                                                width: 28.w,
                                                height: 28.h,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor: AlwaysStoppedAnimation(
                                                      AppColors.textBlack),
                                                ),
                                              ),
                                            ),
                                            errorWidget: (_, __, ___) =>
                                                _defaultAvatar(),
                                          )
                                        : _defaultAvatar(),
                                  ),
                                ),
                                // Camera badge
                                GestureDetector(
                                  onTap: () => Get.toNamed(AppRoutes.editProfileScreen),
                                  child: Container(
                                    width: 32.w,
                                    height: 32.w,
                                    decoration: BoxDecoration(
                                      color: AppColors.cardDark,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.primaryGold,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.camera_alt,
                                      color: AppColors.primaryGold,
                                      size: 14.sp,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 16.h),

                          // ── Name ────────────────────────────────────
                          Text(
                            name.isNotEmpty ? name : '—',
                            style: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontFamily: 'SF Pro',
                              letterSpacing: 0.3,
                            ),
                          ),

                          SizedBox(height: 6.h),

                          // ── Member Badge ─────────────────────────────
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 14.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGold.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: AppColors.primaryGold.withValues(alpha: 0.4),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              'menu_user_role'.tr,
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryGold,
                                fontFamily: 'SF Pro',
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),

                          SizedBox(height: 28.h),

                          // ── Info Cards ───────────────────────────────
                          _buildInfoCard(
                            icon: Icons.person_outline,
                            label: 'full_name_label'.tr,
                            value: name.isNotEmpty ? name : '—',
                          ),
                          SizedBox(height: 12.h),
                          _buildInfoCard(
                            icon: Icons.email_outlined,
                            label: 'email_address_label'.tr,
                            value: email.isNotEmpty ? email : '—',
                          ),

                          SizedBox(height: 32.h),

                          // ── Edit Profile Button ──────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: 52.h,
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  Get.toNamed(AppRoutes.editProfileScreen),
                              icon: Icon(Icons.edit_outlined,
                                  size: 18.sp, color: AppColors.textBlack),
                              label: Text(
                                'edit_profile'.tr,
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textBlack,
                                  fontFamily: 'SF Pro',
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryGold,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: 16.h),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _defaultAvatar() => Icon(
        Icons.person,
        size: 56.sp,
        color: AppColors.textBlack,
      );

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.borderDark, width: 1),
      ),
      child: Row(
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary.withValues(alpha: 0.5),
                  fontFamily: 'SF Pro',
                  letterSpacing: 0.8,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                  fontFamily: 'SF Pro',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

