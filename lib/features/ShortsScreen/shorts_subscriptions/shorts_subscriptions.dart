import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// ═══════════════════════════════════════════════════════════════════════════════

/// Shows the "You've Reached Today's Free Limit" paywall as a bottom sheet.
///
/// [freeLimit]   — number of free shorts per day (shown in the subtitle).
/// [onUpgrade]   — optional override: called instead of navigating to
///                 [AppRoutes.subscriptionScreen].
/// [contentType] — "Shorts" (default) or e.g. "Stories".
void showShortsLimitDialog({
  required int freeLimit,
  VoidCallback? onUpgrade,
  String contentType = 'Shorts',
}) {
  if (Get.isBottomSheetOpen ?? false) return;

  Get.bottomSheet(
    _ShortsLimitSheet(
      freeLimit:   freeLimit,
      onUpgrade:   onUpgrade,
      contentType: contentType,
    ),
    isScrollControlled: true,
    backgroundColor:    Colors.transparent,
    isDismissible:      true,
    enableDrag:         true,
    ignoreSafeArea:     false,
    enterBottomSheetDuration: const Duration(milliseconds: 320),
    exitBottomSheetDuration:  const Duration(milliseconds: 220),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// Bottom Sheet Content
// ═══════════════════════════════════════════════════════════════════════════════
class _ShortsLimitSheet extends StatelessWidget {
  final int freeLimit;
  final VoidCallback? onUpgrade;
  final String contentType;

  const _ShortsLimitSheet({
    required this.freeLimit,
    this.onUpgrade,
    this.contentType = 'Shorts',
  });

  void _onUpgradeTap() {
    Get.back(); // close sheet first
    if (onUpgrade != null) {
      onUpgrade!();
    } else {
      Get.toNamed(AppRoutes.subscriptionScreen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF111009),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        border: Border(
          top: BorderSide(
            color: AppColors.primaryGold.withValues(alpha: 0.18),
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag handle ──────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.only(top: 12.h, bottom: 4.h),
            child: Container(
              width:  40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color:        Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),

          // ── Scrollable body ──────────────────────────────────────────────
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 28.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // "For You" label
                  Text(
                    'for_you'.tr,
                    style: TextStyle(
                      color:       Colors.white.withValues(alpha: 0.45),
                      fontSize:    13.sp,
                      fontWeight:  FontWeight.w400,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(height: 22.h),

                  // Crown icon
                  const _CrownIcon(),
                  SizedBox(height: 22.h),

                  // Title
                  Text(
                    'reached_free_limit_title'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color:       Colors.white,
                      fontSize:    24.sp,
                      fontWeight:  FontWeight.w700,
                      height:      1.25,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 10.h),

                  // Subtitle
                  Text(
                    "You've watched your $freeLimit free $contentType for today",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color:      Colors.white.withValues(alpha: 0.48),
                      fontSize:   13.sp,
                      fontWeight: FontWeight.w400,
                      height:     1.45,
                    ),
                  ),
                  SizedBox(height: 8.h),

                  // Inline upgrade link
                  GestureDetector(
                    onTap:     _onUpgradeTap,
                    behavior:  HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 4.h),
                      child: Text(
                        'keep_watching_without_limits'.tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color:      AppColors.primaryGold,
                          fontSize:   13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 22.h),

                  // Feature list
                  _HairlineDivider(),
                  _FeatureBullet(
                      label: 'limit_feature_unlimited_shorts'.tr),
                  _HairlineDivider(),
                  _FeatureBullet(label: 'limit_feature_new_daily'.tr),
                  _HairlineDivider(),
                  _FeatureBullet(
                      label: 'limit_feature_stories_qalam'.tr),
                  _HairlineDivider(),
                  SizedBox(height: 28.h),

                  // CTA button
                  _UpgradeButton(
                    onTap:       _onUpgradeTap,
                    contentType: contentType,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Sub-widgets
// ═══════════════════════════════════════════════════════════════════════════════

class _CrownIcon extends StatelessWidget {
  const _CrownIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width:  120.w,
      height: 120.w,
      child: Stack(
        clipBehavior: Clip.none,
        alignment:    Alignment.center,
        children: [
          // Outer radial glow
          Positioned(
            child: Container(
              width:  200.w,
              height: 200.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primaryGold.withValues(alpha: 0.12),
                    AppColors.primaryGold.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ),

          // Bottom glow bar
          Positioned(
            bottom: 22.h,
            child: Container(
              width:  72.w,
              height: 8.h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.r),
                boxShadow: [
                  BoxShadow(
                    color:       const Color(0xFFE8A020).withValues(alpha: 0.25),
                    blurRadius:  28,
                    spreadRadius: 12,
                  ),
                ],
              ),
            ),
          ),

          // Crown SVG
          SvgPicture.asset(
            'assets/icons/crown_premium.svg',
            colorFilter: const ColorFilter.mode(
              AppColors.primaryGold,
              BlendMode.srcIn,
            ),
            width:  82.sp,
            height: 82.sp,
          ),
        ],
      ),
    );
  }
}

class _FeatureBullet extends StatelessWidget {
  final String label;
  const _FeatureBullet({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 13.h),
      child: Row(
        children: [
          Container(
            width:  27.w,
            height: 27.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryGold.withValues(alpha: 0.85),
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.check_rounded,
              color: AppColors.primaryGold,
              size:  15.sp,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color:      Colors.white.withValues(alpha: 0.92),
                fontSize:   14.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HairlineDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Divider(color: Colors.white.withValues(alpha: 0.08), height: 1);
}

class _UpgradeButton extends StatelessWidget {
  final VoidCallback onTap;
  final String contentType;

  const _UpgradeButton({
    required this.onTap,
    this.contentType = 'Shorts',
  });

  @override
  Widget build(BuildContext context) {
    final buttonText = contentType.toLowerCase() == 'shorts'
        ? 'watch_unlimited_shorts'.tr
        : 'Watch Unlimited $contentType';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width:  double.infinity,
        height: 54.h,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin:  Alignment.topLeft,
            end:    Alignment.bottomRight,
            colors: [Color(0xFFE8B84B), Color(0xFFC48A18)],
          ),
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color:       AppColors.primaryGold.withValues(alpha: 0.35),
              blurRadius:  20,
              offset:      const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(
            buttonText,
            style: TextStyle(
              color:        Colors.black,
              fontSize:     15.sp,
              fontWeight:   FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }
}