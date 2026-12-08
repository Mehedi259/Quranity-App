import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/constants/app_assets.dart';
import 'package:quranity/core/services/notification_service.dart';
import 'package:quranity/widgets/reusable_gradient.dart';
import 'package:quranity/widgets/custom_navigation_bar.dart';
import '../settings/settings/Notifications/notification_screen.dart';
import 'home_all_widgets/home_all_widgets.dart';
import 'home_controller.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: GradientBackground(
        child: SafeArea(
          child: Obx(() {
            if (controller.isLoading.value) {
              return _buildLoadingState();
            }

            if (controller.hasError.value) {
              return _buildErrorState();
            }

            return RefreshIndicator(
              onRefresh: () => controller.refreshPrayerTimes(),
              color: const Color(0xFFD4AF37),
              child: GestureDetector(
                onTap: () {
                  // Dismiss keyboard when tapping outside search
                  if (controller.isSearchActive.value) {
                    controller.searchFocusNode.unfocus();
                  }
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: 10.w), // Global 10.w padding
                    child: Obx(() {
                      final query = controller.searchQuery.value;
                      final isSearching = query.trim().isNotEmpty;

                      return Column(
                        children: [
                          SizedBox(height: 20.h),
                          _buildTopBar(),
                          SizedBox(height: 12.h),

                          // Prayer notification health banner — shows only
                          // when permissions are missing on Android.
                          const _PrayerNotificationHealthBanner(),

                          SizedBox(height: 8.h),

                          // ── Filtered Sections ──
                          if (!isSearching ||
                              controller.isSectionVisible('time_cards')) ...[
                            const LocationDisabledOverlay(
                                child: TimeCardsWidget(), showText: false),
                            SizedBox(height: 20.h),
                          ],

                          if (!isSearching ||
                              controller.isSectionVisible('prayer_label')) ...[
                            LocationDisabledOverlay(
                                child: _buildPrayerTimesLabel(),
                                showText: false),
                            SizedBox(height: 20.h),
                          ],

                          if (!isSearching ||
                              controller.isSectionVisible('next_prayer')) ...[
                            const LocationDisabledOverlay(
                                child: NextPrayerCard(), showText: true),
                            SizedBox(height: 20.h),
                          ],

                          if (!isSearching ||
                              controller.isSectionVisible('prayer_grid')) ...[
                            const LocationDisabledOverlay(
                                child: PrayerTimesGrid(), showText: false),
                            SizedBox(height: 20.h),
                          ],

                          if (!isSearching ||
                              controller.isSectionVisible('daily_verse')) ...[
                            const DailyVerseCard(),
                            SizedBox(height: 20.h),
                          ],

                          if (!isSearching ||
                              controller.isSectionVisible('makruh_nafal')) ...[
                            const LocationDisabledOverlay(
                                child: MakruhAndNafalSection(),
                                showText: false),
                          ],

                          // ── No Results State ──
                          if (isSearching && !controller.hasSearchResults)
                            _buildNoSearchResults(),

                          SizedBox(height: 90.h),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
      bottomNavigationBar: CustomNavbar(),
    );
  }

  // ─── No Search Results ───────────────────────────────────────────────
  Widget _buildNoSearchResults() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 60.h, horizontal: 20.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            color: const Color(0xFF5A5A5A),
            size: 48.sp,
          ),
          SizedBox(height: 16.h),
          Text(
            'no_results_found'.tr,
            style: TextStyle(
              fontSize: 16.sp,
              color: const Color(0xFF9E9E9E),
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 8.h),
          Text(
            'search_try_hint'.tr,
            style: TextStyle(
              fontSize: 12.sp,
              color: const Color(0xFF666666),
              fontWeight: FontWeight.w400,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        child: Column(
          children: [
            SizedBox(height: 20.h),
            _skeletonTopBar(),
            SizedBox(height: 20.h),
            _skeletonTimeCards(),
            SizedBox(height: 20.h),
            _skeletonPrayerLabel(),
            SizedBox(height: 20.h),
            _skeletonNextPrayerCard(),
            SizedBox(height: 20.h),
            _skeletonPrayerGrid(),
            SizedBox(height: 20.h),
            _skeletonDailyVerseCard(),
            SizedBox(height: 20.h),
            _skeletonMakruhNafal(),
            SizedBox(height: 90.h),
          ],
        ),
      ),
    );
  }

  // ─── Shimmer helper ──────────────────────────────────────────────
  Widget _shimmerBox({
    required double width,
    required double height,
    double radius = 12,
  }) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF2A2A2A),
      highlightColor: const Color(0xFF3E3E3E),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  // ─── Top Bar (menu + search + bell) ─────────────────────────────
  Widget _skeletonTopBar() {
    return Row(
      children: [
        _shimmerBox(width: 48.w, height: 48.h, radius: 50),
        SizedBox(width: 12.w),
        Expanded(
            child:
                _shimmerBox(width: double.infinity, height: 50.h, radius: 50)),
        SizedBox(width: 12.w),
        _shimmerBox(width: 48.w, height: 48.h, radius: 50),
      ],
    );
  }

  // ─── Time Cards (Sunrise/Sunset + Mecca/Local) ────────────────────
  Widget _skeletonTimeCards() {
    return Row(
      children: [
        Expanded(child: _skeletonSingleTimeCard()),
        SizedBox(width: 12.w),
        Expanded(child: _skeletonSingleTimeCard()),
      ],
    );
  }

  Widget _skeletonSingleTimeCard() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF2A2A2A),
      highlightColor: const Color(0xFF3E3E3E),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 18.h),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                          color: Color(0xFF3E3E3E), shape: BoxShape.circle)),
                  SizedBox(height: 16.h),
                  Container(
                      width: 44.w,
                      height: 10.h,
                      decoration: BoxDecoration(
                          color: const Color(0xFF3E3E3E),
                          borderRadius: BorderRadius.circular(6))),
                  SizedBox(height: 8.h),
                  Container(
                      width: 52.w,
                      height: 14.h,
                      decoration: BoxDecoration(
                          color: const Color(0xFF3E3E3E),
                          borderRadius: BorderRadius.circular(6))),
                ],
              ),
            ),
            Container(
                width: 1.5.w, height: 110.h, color: const Color(0xFF3E3E3E)),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                          color: Color(0xFF3E3E3E), shape: BoxShape.circle)),
                  SizedBox(height: 16.h),
                  Container(
                      width: 44.w,
                      height: 10.h,
                      decoration: BoxDecoration(
                          color: const Color(0xFF3E3E3E),
                          borderRadius: BorderRadius.circular(6))),
                  SizedBox(height: 8.h),
                  Container(
                      width: 52.w,
                      height: 14.h,
                      decoration: BoxDecoration(
                          color: const Color(0xFF3E3E3E),
                          borderRadius: BorderRadius.circular(6))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Prayer Times Label (divider + badge) ─────────────────────────
  Widget _skeletonPrayerLabel() {
    return Row(
      children: [
        Expanded(
            child: _shimmerBox(width: double.infinity, height: 1.h, radius: 2)),
        SizedBox(width: 16.w),
        _shimmerBox(width: 110.w, height: 28.h, radius: 24),
        SizedBox(width: 16.w),
        Expanded(
            child: _shimmerBox(width: double.infinity, height: 1.h, radius: 2)),
      ],
    );
  }

  // ─── Next Prayer Card ─────────────────────────────────────────────
  Widget _skeletonNextPrayerCard() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF2A2A2A),
      highlightColor: const Color(0xFF3A3A2A),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(children: [
              Container(
                  width: 20.w,
                  height: 20.h,
                  decoration: BoxDecoration(
                      color: const Color(0xFF3A3A2A),
                      borderRadius: BorderRadius.circular(4))),
              SizedBox(width: 8.w),
              Container(
                  width: 80.w,
                  height: 12.h,
                  decoration: BoxDecoration(
                      color: const Color(0xFF3A3A2A),
                      borderRadius: BorderRadius.circular(6))),
            ]),
            SizedBox(height: 20.h),
            // Main: prayer name + circular
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                        width: 160.w,
                        height: 52.h,
                        decoration: BoxDecoration(
                            color: const Color(0xFF3A3A2A),
                            borderRadius: BorderRadius.circular(8))),
                    SizedBox(height: 8.h),
                    Container(
                        width: 90.w,
                        height: 24.h,
                        decoration: BoxDecoration(
                            color: const Color(0xFF3A3A2A),
                            borderRadius: BorderRadius.circular(6))),
                  ],
                ),
                Container(
                    width: 110.w,
                    height: 110.h,
                    decoration: const BoxDecoration(
                        color: Color(0xFF3A3A2A), shape: BoxShape.circle)),
              ],
            ),
            SizedBox(height: 20.h),
            Container(height: 1.h, color: const Color(0xFF3A3A2A)),
            SizedBox(height: 16.h),
            // Footer
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                    width: 120.w,
                    height: 14.h,
                    decoration: BoxDecoration(
                        color: const Color(0xFF3A3A2A),
                        borderRadius: BorderRadius.circular(6))),
                Container(
                    width: 80.w,
                    height: 14.h,
                    decoration: BoxDecoration(
                        color: const Color(0xFF3A3A2A),
                        borderRadius: BorderRadius.circular(6))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Prayer Times Grid (5 cells) ──────────────────────────────────
  Widget _skeletonPrayerGrid() {
    return Row(
      children: List.generate(5, (i) {
        return Expanded(
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 4.w),
            child: Shimmer.fromColors(
              baseColor: const Color(0xFF2A2A2A),
              highlightColor: const Color(0xFF3E3E3E),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  children: [
                    Container(
                        width: 36.w,
                        height: 10.h,
                        decoration: BoxDecoration(
                            color: const Color(0xFF3E3E3E),
                            borderRadius: BorderRadius.circular(5))),
                    SizedBox(height: 6.h),
                    Container(
                        width: 40.w,
                        height: 14.h,
                        decoration: BoxDecoration(
                            color: const Color(0xFF3E3E3E),
                            borderRadius: BorderRadius.circular(5))),
                    SizedBox(height: 2.h),
                    Container(
                        width: 24.w,
                        height: 9.h,
                        decoration: BoxDecoration(
                            color: const Color(0xFF3E3E3E),
                            borderRadius: BorderRadius.circular(5))),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ─── Daily Verse Card ─────────────────────────────────────────────
  Widget _skeletonDailyVerseCard() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF2A2A2A),
      highlightColor: const Color(0xFF3A3530),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge
            Container(
                width: 120.w,
                height: 30.h,
                decoration: BoxDecoration(
                    color: const Color(0xFF3A3530),
                    borderRadius: BorderRadius.circular(24))),
            SizedBox(height: 32.h),
            // Arabic text lines
            Center(
                child: Container(
                    width: 260.w,
                    height: 30.h,
                    decoration: BoxDecoration(
                        color: const Color(0xFF3A3530),
                        borderRadius: BorderRadius.circular(8)))),
            SizedBox(height: 10.h),
            Center(
                child: Container(
                    width: 200.w,
                    height: 30.h,
                    decoration: BoxDecoration(
                        color: const Color(0xFF3A3530),
                        borderRadius: BorderRadius.circular(8)))),
            SizedBox(height: 30.h),
            // Translation lines
            Center(
                child: Container(
                    width: 280.w,
                    height: 14.h,
                    decoration: BoxDecoration(
                        color: const Color(0xFF3A3530),
                        borderRadius: BorderRadius.circular(6)))),
            SizedBox(height: 8.h),
            Center(
                child: Container(
                    width: 220.w,
                    height: 14.h,
                    decoration: BoxDecoration(
                        color: const Color(0xFF3A3530),
                        borderRadius: BorderRadius.circular(6)))),
            SizedBox(height: 24.h),
            Container(height: 1.h, color: const Color(0xFF3A3530)),
            SizedBox(height: 20.h),
            // Surah info
            Center(
                child: Container(
                    width: 140.w,
                    height: 11.h,
                    decoration: BoxDecoration(
                        color: const Color(0xFF3A3530),
                        borderRadius: BorderRadius.circular(6)))),
          ],
        ),
      ),
    );
  }

  // ─── Makruh & Nafal Section (2 side-by-side cards) ────────────────
  Widget _skeletonMakruhNafal() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 55, child: _skeletonSideCard()),
        SizedBox(width: 10.w),
        Expanded(flex: 45, child: _skeletonSideCard()),
      ],
    );
  }

  Widget _skeletonSideCard() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF2A2A2A),
      highlightColor: const Color(0xFF3E3E3E),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(children: [
              Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                      color: Color(0xFF3E3E3E), shape: BoxShape.circle)),
              SizedBox(width: 6.w),
              Container(
                  width: 90.w,
                  height: 12.h,
                  decoration: BoxDecoration(
                      color: const Color(0xFF3E3E3E),
                      borderRadius: BorderRadius.circular(6))),
            ]),
            SizedBox(height: 16.h),
            // Rows
            ...List.generate(
                3,
                (i) => Padding(
                      padding: EdgeInsets.only(bottom: i < 2 ? 12.h : 0),
                      child: Row(children: [
                        Container(
                            width: 48.w,
                            height: 12.h,
                            decoration: BoxDecoration(
                                color: const Color(0xFF3E3E3E),
                                borderRadius: BorderRadius.circular(5))),
                        SizedBox(width: 4.w),
                        Expanded(
                            child: Container(
                                height: 12.h,
                                decoration: BoxDecoration(
                                    color: const Color(0xFF3E3E3E),
                                    borderRadius: BorderRadius.circular(5)))),
                      ]),
                    )),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(10.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 48.sp),
            SizedBox(height: 16.h),
            Text(
              controller.errorMessage.value,
              style: TextStyle(color: Colors.white, fontSize: 14.sp),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: () => controller.refreshPrayerTimes(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4AF37),
                padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 12.h),
              ),
              child: Text(
                'retry'.tr,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Obx(() {
      final isSearching = controller.isSearchActive.value;

      return Row(
        children: [
          // ⭐ Menu / Back button
          GestureDetector(
            onTap: isSearching
                ? controller.clearSearch
                : controller.openMenuDrawer,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48.w,
              height: 48.h,
              decoration: BoxDecoration(
                color: isSearching
                    ? AppColors.medGrey.withValues(alpha: 0.8)
                    : AppColors.medGrey,
                borderRadius: BorderRadius.circular(50.r),
              ),
              child: Icon(
                isSearching ? Icons.arrow_back_rounded : Icons.menu,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // ⭐ Search Bar — real TextField
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (!isSearching) controller.activateSearch();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 50.h,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: BoxDecoration(
                  color: isSearching
                      ? AppColors.medGrey.withValues(alpha: 0.9)
                      : AppColors.medGrey,
                  borderRadius: BorderRadius.circular(50.r),
                  border: isSearching
                      ? Border.all(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.3),
                          width: 1,
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search,
                      color: isSearching
                          ? const Color(0xFFD4AF37)
                          : AppColors.textWhite,
                      size: 20,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: isSearching
                          ? TextField(
                              controller: controller.searchTextController,
                              focusNode: controller.searchFocusNode,
                              onChanged: controller.onSearchChanged,
                              maxLines: 1,
                              textInputAction: TextInputAction.search,
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: Colors.white,
                                overflow: TextOverflow.ellipsis,
                              ),
                              cursorColor: const Color(0xFFD4AF37),
                              decoration: InputDecoration(
                                hintText: 'search_hint'.tr,
                                hintStyle: TextStyle(
                                  fontSize: 14.sp,
                                  color:
                                      AppColors.hintText.withValues(alpha: 0.6),
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            )
                          : Text(
                              'search_hint'.tr,
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: AppColors.hintText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                    // Clear button when there's text
                    if (isSearching && controller.searchQuery.value.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          controller.searchTextController.clear();
                          controller.onSearchChanged('');
                        },
                        child: Padding(
                          padding: EdgeInsets.only(left: 4.w),
                          child: Icon(
                            Icons.close_rounded,
                            color: const Color(0xFF9E9E9E),
                            size: 18.sp,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // ⭐ Notification bell (hidden during search)
          if (!isSearching)
            Obx(() {
              final hasUnread = controller.hasUnreadNotifications;
              return GestureDetector(
                onTap: controller.openNotifications,
                child: Stack(
                  children: [
                    Container(
                      width: 48.w,
                      height: 48.h,
                      decoration: BoxDecoration(
                        color: hasUnread
                            ? AppColors.primaryGold.withValues(alpha: 0.18)
                            : AppColors.medGrey,
                        borderRadius: BorderRadius.circular(50.r),
                        border: hasUnread
                            ? Border.all(
                                color: AppColors.primaryGold
                                    .withValues(alpha: 0.5),
                              )
                            : null,
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          AppAssets.notification,
                          width: 20.w,
                          height: 20.h,
                        ),
                      ),
                    ),
                    if (hasUnread)
                      Positioned(
                        top: 9,
                        right: 14,
                        child: Container(
                          width: 6.w,
                          height: 6.h,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
        ],
      );
    });
  }

  Widget _buildPrayerTimesLabel() {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Horizontal line (left + right)
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 1.h,
                  color: const Color(0xFF3A3A3A),
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Container(
                  height: 1.h,
                  color: const Color(0xFF3A3A3A),
                ),
              ),
            ],
          ),
          // Label with white background and shadow
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 18.w,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              'prayer_times'.tr,
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.black,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w400,
                height: 1.33,
                letterSpacing: 1.20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Location Disabled Overlay ───────────────────────────────────────
class LocationDisabledOverlay extends StatelessWidget {
  final Widget child;
  final bool showText;
  const LocationDisabledOverlay({
    Key? key,
    required this.child,
    this.showText = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();
    return Obx(() {
      if (controller.isLocationEnabled.value) return child;

      return Stack(
        children: [
          // Blur / fade the underlying card
          Opacity(
            opacity: 0.25,
            child: IgnorePointer(child: child),
          ),
          // Overlay message (Glassmorphism) - only show if requested
          if (showText)
            Positioned.fill(
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30.r),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(30.r),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_off_rounded,
                              color: Colors.white70, size: 14.sp),
                          SizedBox(width: 8.w),
                          Text(
                            'location_services'.tr + ' ' + 'off'.tr,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PRAYER NOTIFICATION HEALTH BANNER
// Shows when permissions are missing so user can fix them in one tap.
// Hidden when notifications are healthy or on iOS.
// ═══════════════════════════════════════════════════════════════════════════
class _PrayerNotificationHealthBanner extends StatelessWidget {
  const _PrayerNotificationHealthBanner();

  @override
  Widget build(BuildContext context) {
    final svc = Get.find<NotificationService>();
    return Obx(() {
      final issue = svc.notificationHealthIssue.value;
      if (issue == null) return const SizedBox.shrink();

      final String title;
      final String subtitle;
      switch (issue) {
        case 'permission':
          title = 'Enable notifications';
          subtitle = 'Prayer alarms cannot fire without notification permission';
          break;
        case 'exactAlarm':
          title = 'Allow exact prayer alarms';
          subtitle =
              'Required so prayer notifications arrive at the correct time';
          break;
        default:
          return const SizedBox.shrink();
      }

      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 6.w),
        child: GestureDetector(
          onTap: () => Get.to(() => const NotificationsScreen()),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFFFA726).withValues(alpha: 0.18),
                  const Color(0xFFFF7043).withValues(alpha: 0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: const Color(0xFFFFA726).withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFA726).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(
                    Icons.notifications_off_outlined,
                    color: const Color(0xFFFFA726),
                    size: 20.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'SF Pro',
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 10.sp,
                          fontFamily: 'SF Pro',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Icon(
                  Icons.arrow_forward_ios,
                  color: const Color(0xFFFFA726),
                  size: 14.sp,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
