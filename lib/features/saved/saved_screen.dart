// ============================================================================
// SAVED SCREEN — Shows saved Surahs & Hadith collections
// Matches the Quran/Hadith list style exactly
// ============================================================================

import 'dart:math' show cos, sin, pi;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/services/save_service.dart';
import '../../../features/Quran/hadith/hadith_collection_model.dart';
import '../../../features/Quran/models/surah_model.dart';
import '../../../widgets/custom_navigation_bar.dart';
import '../../../widgets/reusable_gradient.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late SaveService _saveService;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _saveService = Get.find<SaveService>();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        useRadialGradient: true,
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              _buildTabBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildSurahList(),
                    _buildHadithList(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const CustomNavbar(),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 12.h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              width: 36.w,
              height: 36.h,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 16.sp),
            ),
          ),
          SizedBox(width: 12.w),
          // Dynamic title based on tab
          AnimatedBuilder(
            animation: _tabController,
            builder: (_, __) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
              _tabController.index == 0 ? 'saved_quran'.tr : 'saved_hadith'.tr,
                  style: TextStyle(
                    fontFamily: 'SF Pro',
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                Text(
                  'read_recite_reflect'.tr,
                  style: TextStyle(
                    fontFamily: 'SF Pro',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Icon(Icons.bookmark_rounded,
              color: AppColors.primaryGold, size: 22.sp),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      child: Row(
        children: [
          Expanded(child: _buildTab(0, 'tab_quran'.tr)),
          SizedBox(width: 12.w),
          Expanded(child: _buildTab(1, 'tab_hadith'.tr)),
        ],
      ),
    );
  }

  Widget _buildTab(int index, String label) {
    return AnimatedBuilder(
      animation: _tabController,
      builder: (_, __) {
        final isSelected = _tabController.index == index;
        return GestureDetector(
          onTap: () => _tabController.animateTo(index),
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
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.black : Colors.white,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Saved Surahs ──────────────────────────────────────────────────────────
  Widget _buildSurahList() {
    return Obx(() {
      final surahs = _saveService.savedSurahs;
      if (surahs.isEmpty) {
        return _buildEmpty('saved_no_surahs'.tr, 'saved_no_surahs_hint'.tr);
      }
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
        itemCount: surahs.length,
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        itemBuilder: (context, index) {
          final surah = surahs[index];
          return _SavedSurahCard(
            surah: surah,
            onTap: () => Get.toNamed(AppRoutes.surahDetail, arguments: surah),
            onRemove: () => _saveService.removeSurah(surah.number),
          );
        },
      );
    });
  }

  // ── Saved Hadiths ─────────────────────────────────────────────────────────
  Widget _buildHadithList() {
    return Obx(() {
      final hadiths = _saveService.savedHadiths;
      if (hadiths.isEmpty) {
        return _buildEmpty('saved_no_hadiths'.tr, 'saved_no_hadiths_hint'.tr);
      }
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
        itemCount: hadiths.length,
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        itemBuilder: (context, index) {
          final hadith = hadiths[index];
          return _SavedHadithCard(
            collection: hadith,
            onTap: () =>
                Get.toNamed(AppRoutes.hadithDetail, arguments: hadith),
            onRemove: () => _saveService.removeHadith(hadith.id),
          );
        },
      );
    });
  }

  Widget _buildEmpty(String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border_rounded,
              color: Colors.white.withValues(alpha: 0.2), size: 56.sp),
          SizedBox(height: 16.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          SizedBox(height: 8.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 40.w),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'SF Pro',
                fontSize: 13.sp,
                color: Colors.white.withValues(alpha: 0.35),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Saved Surah Card ──────────────────────────────────────────────────────────
class _SavedSurahCard extends StatelessWidget {
  final Surah surah;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _SavedSurahCard({
    required this.surah,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isMakki = surah.revelationType.toLowerCase() == 'meccan';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.primaryGold.withValues(alpha: 0.3),
            width: 1.w,
          ),
        ),
        child: Row(
          children: [
            // Hexagon number badge
            _HexBadge(number: surah.number),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      _RevelationTag(isMakki: isMakki),
                      SizedBox(width: 6.w),
                      Text(
                        '${surah.numberOfAyahs} ${'verses'.tr}',
                        style: TextStyle(
                          fontFamily: 'SF Pro',
                          fontSize: 11.sp,
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 70.w),
              child: Text(
                surah.nameArabic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGold,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: onRemove,
              child: Icon(Icons.bookmark_remove_rounded,
                  color: AppColors.primaryGold, size: 20.sp),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Saved Hadith Card ─────────────────────────────────────────────────────────
class _SavedHadithCard extends StatelessWidget {
  final HadithCollection collection;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _SavedHadithCard({
    required this.collection,
    required this.onTap,
    required this.onRemove,
  });

  Color _parseColor(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.primaryGold;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _parseColor(collection.color);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 1.w,
          ),
        ),
        child: Row(
          children: [
            // Color circle icon
            Container(
              width: 44.w,
              height: 44.h,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(
                    color: color.withValues(alpha: 0.35), width: 1.5.w),
              ),
              child: Center(
                child: Icon(Icons.book_rounded, color: color, size: 20.sp),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    collection.nameEnglish,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    '${collection.totalHadiths} ${'hadiths_count'.tr}  ·  ${collection.narrator}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 11.sp,
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 70.w),
              child: Text(
                collection.nameArabic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: onRemove,
              child: Icon(Icons.bookmark_remove_rounded,
                  color: AppColors.primaryGold, size: 20.sp),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Hex Badge helper ──────────────────────────────────────────────────────────
class _HexBadge extends StatelessWidget {
  final int number;
  const _HexBadge({required this.number});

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
            painter: _HexPainter(),
          ),
          Text(
            '$number',
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: number > 99 ? 11.sp : 14.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = const Color(0xFF2A2A2A)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path();
    final cx = size.width / 2, cy = size.height / 2, r = size.width / 2;
    for (int i = 0; i < 6; i++) {
      final a = (60 * i - 30) * pi / 180;
      final x = cx + r * cos(a), y = cy + r * sin(a);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

// ── Revelation tag helper ─────────────────────────────────────────────────────
class _RevelationTag extends StatelessWidget {
  final bool isMakki;
  const _RevelationTag({required this.isMakki});

  @override
  Widget build(BuildContext context) {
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
          color:
              isMakki ? const Color(0xFFD4A574) : const Color(0xFF4CAF50),
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

