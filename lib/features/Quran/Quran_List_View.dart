// ============================================================================
// QURAN LIST VIEW - WITH SELECTION UI
// Location: lib/features/Quran/Quran_List_View.dart
// ============================================================================

import 'dart:math' show cos, sin, pi;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/features/Quran/quran_list_controller.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/custom_navigation_bar.dart';
import '../../widgets/reusable_gradient.dart';
import 'package:shimmer/shimmer.dart'; // Added Shimmer for skeleton loading
import 'models/surah_model.dart';

class QuranListView extends GetView<QuranListController> {
  const QuranListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        useRadialGradient: true,
        child: SafeArea(
          child: Column(
            children: [
              Obx(() => controller.isSelectionMode.value
                  ? _buildSelectionAppBar()
                  : _buildAppBar()),
              _buildTabBar(),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                      itemCount: 8,
                      separatorBuilder: (_, __) => SizedBox(height: 12.h),
                      itemBuilder: (_, __) => _buildSkeletonCard(),
                    );
                  }
                  if (controller.errorMessage.value.isNotEmpty &&
                      controller.filteredSurahList.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            color: Colors.white.withValues(alpha: 0.4),
                            size: 48.sp,
                          ),
                          SizedBox(height: 16.h),
                          Text(
                            'failed_to_load_surahs'.tr,
                            style: TextStyle(
                              fontFamily: 'SF Pro',
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            'check_connection'.tr,
                            style: TextStyle(
                              fontFamily: 'SF Pro',
                              fontSize: 13.sp,
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          SizedBox(height: 20.h),
                          GestureDetector(
                            onTap: () => controller.loadSurahs(),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 24.w, vertical: 10.h),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGold,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                'retry'.tr,
                                style: TextStyle(
                                  fontFamily: 'SF Pro',
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return _buildSurahList();
                }),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const CustomNavbar(),
    );
  }

  // ── Skeleton UI for Loading State ──────────────────────────────────────────
  Widget _buildSkeletonCard() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF1E1E1E),
      highlightColor: const Color(0xFF2E2E2E),
      child: Container(
        height: 80.h,
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.05),
            width: 1.w,
          ),
        ),
        child: Row(
          children: [
            // Hexagon placeholder
            Container(
              width: 44.w,
              height: 44.h,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 12.w),
            // Middle section
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120.w,
                    height: 14.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Container(
                    width: 70.w,
                    height: 10.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ],
              ),
            ),
            // Right section
            SizedBox(width: 8.w),
            Container(
              width: 50.w,
              height: 20.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Regular AppBar
  Widget _buildAppBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 12.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'quran_app_title'.tr,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'quran_app_subtitle'.tr,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.6),
                  height: 1.2,
                ),
              ),
            ],
          ),
          Container(
            width: 40.w,
            height: 40.h,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => controller.goToSaved(),
              icon: Icon(
                Icons.bookmark_border,
                color: Colors.white,
                size: 22.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Selection Mode AppBar
  Widget _buildSelectionAppBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 12.h),
      decoration: BoxDecoration(
        color: AppColors.primaryGold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(16.r),
          bottomRight: Radius.circular(16.r),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              // Close selection mode
              GestureDetector(
                onTap: () => controller.clearSelection(),
                child: Container(
                  width: 40.w,
                  height: 40.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 20.sp,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              // Selected count
              Obx(() => Text(
                '${controller.selectedSurahs.length} ${'selected'.tr}',
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  height: 1.2,
                ),
              )),
            ],
          ),
          Row(
            children: [
              // Select All button
              GestureDetector(
                onTap: () {
                  if (controller.selectedSurahs.length ==
                      controller.filteredSurahList.length) {
                    controller.clearSelection();
                  } else {
                    controller.selectAll();
                  }
                },
                child: Container(
                  padding:
                  EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Obx(() => Text(
                    controller.selectedSurahs.length ==
                        controller.filteredSurahList.length
                        ? 'deselect_all'.tr
                        : 'select_all'.tr,
                    style: TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                      height: 1.2,
                    ),
                  )),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: [
          Expanded(
            child: Obx(() => _buildTab(
              label: 'tab_quran'.tr,
              isSelected: controller.selectedTab.value == 0,
              onTap: () => controller.changeTab(0),
            )),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Obx(() => _buildTab(
              label: 'tab_hadith'.tr,
              isSelected: controller.selectedTab.value == 1,
              onTap: () => controller.changeTab(1),
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44.h,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGold : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withValues(alpha: 0.2),
            width: 1.w,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.black : Colors.white,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSurahList() {
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
      itemCount: controller.filteredSurahList.length,
      separatorBuilder: (context, index) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        final surah = controller.filteredSurahList[index];
        return Obx(() => _SurahCard(
          surah: surah,
          isSelected: controller.selectedSurahs.contains(surah.number),
          isSelectionMode: controller.isSelectionMode.value,
          isLastOpened: controller.lastOpenedSurahNumber.value == 0
              ? index == 0
              : controller.lastOpenedSurahNumber.value == surah.number,
          isSaved: controller.isSurahSaved(surah.number),
          onTap: () => controller.navigateToSurahDetail(surah),
          onLongPress: () => controller.onLongPress(surah),
          onSave: () => controller.toggleSurahSave(surah),
        ));
      },
    );
  }
}

// ============================================================================
// SURAH CARD WIDGET - WITH SELECTION STATE
// ============================================================================

class _SurahCard extends StatelessWidget {
  final Surah surah;
  final bool isSelected;
  final bool isSelectionMode;
  final bool isLastOpened;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onSave;

  const _SurahCard({
    required this.surah,
    required this.isSelected,
    required this.isSelectionMode,
    required this.isLastOpened,
    required this.isSaved,
    required this.onTap,
    required this.onLongPress,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryGold.withValues(alpha: 0.15)
              : const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryGold
                : isLastOpened
                    ? AppColors.primaryGold.withValues(alpha: 0.6)
                    : Colors.white.withValues(alpha: 0.05),
            width: isSelected
                ? 1.5.w
                : isLastOpened
                    ? 1.5.w
                    : 1.w,
          ),
        ),
        child: Row(
          children: [
            // Selection indicator or Hexagon — fixed size, no flex
            if (isSelectionMode)
              _buildSelectionIndicator(isSelected)
            else
              _HexagonBadge(number: surah.number),

            SizedBox(width: 12.w),

            // Surah info — takes remaining space
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    surah.nameEnglish,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                  SizedBox(height: 5.h),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildRevelationTag(surah.revelationType),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          '${surah.numberOfAyahs} ${'verses'.tr}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'SF Pro',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.5),
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(width: 8.w),

            // Arabic name + "currently reading" dot
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLastOpened) ...[
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4.r),
                      border: Border.all(
                        color: AppColors.primaryGold.withValues(alpha: 0.5),
                        width: 0.8.w,
                      ),
                    ),
                    child: Text(
                      'reading_status'.tr,
                      style: TextStyle(
                        fontFamily: 'SF Pro',
                        fontSize: 8.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGold,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  SizedBox(height: 3.h),
                ],
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 80.w),
                  child: Text(
                    surah.nameArabic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: isLastOpened ? AppColors.primaryGold : Colors.white,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),

            // Bookmark + arrow — only in normal mode
            if (!isSelectionMode) ...[
              SizedBox(width: 6.w),
              GestureDetector(
                onTap: onSave,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.all(4.w),
                  child: Icon(
                    isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: isSaved ? AppColors.primaryGold : Colors.white.withValues(alpha: 0.3),
                    size: 18.sp,
                  ),
                ),
              ),
              SizedBox(width: 2.w),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 13.sp,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionIndicator(bool selected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 44.w,
      height: 44.h,
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primaryGold
            : Colors.white.withValues(alpha: 0.07),
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? AppColors.primaryGold
              : Colors.white.withValues(alpha: 0.3),
          width: 1.5.w,
        ),
      ),
      child: selected
          ? Icon(Icons.check_rounded, color: Colors.black, size: 22.sp)
          : const SizedBox.shrink(),
    );
  }

  Widget _buildRevelationTag(String revelationType) {
    final isMakki = revelationType.toLowerCase() == 'meccan';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: isMakki
            ? const Color(0xFF8B7355).withValues(alpha: 0.2)
            : const Color(0xFF4A9B6E).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4.r),
      ),
      child: Text(
        isMakki ? 'makki'.tr : 'madani'.tr,
        style: TextStyle(
          fontFamily: 'SF Pro',
          fontSize: 9.sp,
          fontWeight: FontWeight.w600,
          color: isMakki ? const Color(0xFFD4A574) : const Color(0xFF4CAF50),
          height: 1.2,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

// ============================================================================
// HEXAGON BADGE WIDGET
// ============================================================================

class _HexagonBadge extends StatelessWidget {
  final int number;

  const _HexagonBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44.w,
      height: 44.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(44.w, 44.h),
            painter: _HexagonPainter(
              color: const Color(0xFF2A2A2A),
              borderColor: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Text(
            '$number',
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: number > 99 ? 11.sp : 14.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// HEXAGON PAINTER
// ============================================================================

class _HexagonPainter extends CustomPainter {
  final Color color;
  final Color borderColor;

  _HexagonPainter({
    required this.color,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final path = _createHexagonPath(size);

    canvas.drawPath(path, paint);
    canvas.drawPath(path, borderPaint);
  }

  Path _createHexagonPath(Size size) {
    final path = Path();
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final radius = size.width / 2;

    for (int i = 0; i < 6; i++) {
      final angle = (60 * i - 30) * pi / 180;
      final x = centerX + radius * cos(angle);
      final y = centerY + radius * sin(angle);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

