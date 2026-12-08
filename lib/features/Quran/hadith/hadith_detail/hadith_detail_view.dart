// ============================================================================
// HADITH DETAIL VIEW — matches screenshot exactly
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../widgets/reusable_gradient.dart';
import '../../../../data/providers/hadith_api_provider.dart';
import 'hadith_detail_controller.dart';

class HadithDetailView extends GetView<HadithDetailController> {
  const HadithDetailView({super.key});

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
              Expanded(
                child: Obx(() {
                  // Full collection loading (first time — downloads all hadiths)
                  if (controller.isLoadingCollection.value) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(color: AppColors.primaryGold),
                          SizedBox(height: 16.h),
                          Text(
                            'loading_collection'.tr,
                            style: TextStyle(
                              fontFamily: 'SF Pro',
                              fontSize: 14.sp,
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            'loading_first_time'.tr,
                            style: TextStyle(
                              fontFamily: 'SF Pro',
                              fontSize: 12.sp,
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  // Chapter hadiths loading
                  if (controller.isLoadingHadiths.value && controller.hadiths.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.primaryGold),
                    );
                  }
                  // Error with no data
                  if (controller.errorMessage.value.isNotEmpty && controller.hadiths.isEmpty) {
                    return _buildErrorState();
                  }
                  return _buildBody();
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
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
              child: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16.sp),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                controller.collection.nameEnglish,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Obx(() => GestureDetector(
            onTap: () => controller.toggleSave(),
            child: Container(
              width: 36.w,
              height: 36.h,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                controller.isSaved.value ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: controller.isSaved.value ? AppColors.primaryGold : Colors.white,
                size: 18.sp,
              ),
            ),
          )),
        ],
      ),
    );
  }

  // ── Body ───────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    return CustomScrollView(
      slivers: [
        // Chapter strip
        SliverToBoxAdapter(child: _buildChapterStrip()),
        // Chapter header card
        SliverToBoxAdapter(child: _buildChapterHeaderCard()),
        // Hadith list
        Obx(() => SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index == controller.hadiths.length) {
                return _buildLoadMoreButton();
              }
              return _buildHadithCard(controller.hadiths[index], index);
            },
            childCount: controller.hadiths.length +
                (controller.hasMore.value ? 1 : 0),
          ),
        )),
        SliverToBoxAdapter(child: SizedBox(height: 24.h)),
      ],
    );
  }

  // ── Chapter strip ──────────────────────────────────────────────────────────
  Widget _buildChapterStrip() {
    return Obx(() {
      if (controller.chapters.isEmpty) return const SizedBox.shrink();
      return SizedBox(
        height: 44.h,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          itemCount: controller.chapters.length,
          itemBuilder: (context, index) {
            final ch = controller.chapters[index];
            final isSelected = controller.selectedChapterIndex.value == index;
            return Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: GestureDetector(
                onTap: () => controller.loadHadithsForChapter(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primaryGold : Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: isSelected ? AppColors.primaryGold : Colors.white.withValues(alpha: 0.1),
                      width: 1.w,
                    ),
                  ),
                  child: Text(
                    'book_number'.trParams({'number': ch.bookNumber.toString()}),
                    style: TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.black : Colors.white,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  // ── Chapter header card ────────────────────────────────────────────────────
  Widget _buildChapterHeaderCard() {
    return Obx(() {
      if (controller.chapters.isEmpty || controller.selectedChapterIndex.value >= controller.chapters.length) {
        return SizedBox(height: 12.h);
      }
      final ch = controller.chapters[controller.selectedChapterIndex.value];
      return Container(
        margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: AppColors.primaryGold.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.primaryGold.withValues(alpha: 0.25),
            width: 1.w,
          ),
        ),
        child: Column(
          children: [
            Text(
              'chapter_number'.trParams({'number': ch.bookNumber.toString()}),
              style: TextStyle(
                fontFamily: 'SF Pro',
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.primaryGold.withValues(alpha: 0.7),
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              ch.nameEnglish,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'SF Pro',
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.3,
              ),
            ),
            if (ch.nameArabic.isNotEmpty) ...[
              SizedBox(height: 4.h),
              Text(
                ch.nameArabic,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 15.sp,
                  color: AppColors.primaryGold.withValues(alpha: 0.8),
                  height: 1.6,
                ),
              ),
            ],
            if (ch.totalHadiths > 0) ...[
              SizedBox(height: 6.h),
              Text(
                '${ch.totalHadiths} ${'hadiths_count'.tr}',
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  // ── Individual Hadith Card ─────────────────────────────────────────────────
  Widget _buildHadithCard(HadithItem hadith, int index) {
    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 1.w,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 0),
            child: Row(
              children: [
                _badge(
                  'hadith_number'.trParams({'number': hadith.hadithNumber}),
                  AppColors.primaryGold.withValues(alpha: 0.12),
                  AppColors.primaryGold.withValues(alpha: 0.35),
                  AppColors.primaryGold,
                ),
                SizedBox(width: 8.w),
                _badge(hadith.grade.toUpperCase(),
                    const Color(0xFF4CAF50).withValues(alpha: 0.12),
                    Colors.transparent,
                    const Color(0xFF4CAF50)),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    final text = hadith.textEnglish.isNotEmpty
                        ? hadith.textEnglish
                        : hadith.textArabic;
                    Clipboard.setData(ClipboardData(text: text));
                    Get.snackbar(
                      'copied'.tr,
                      'hadith_copied'.tr,
                      snackPosition: SnackPosition.TOP,
                      duration: const Duration(seconds: 1),
                      backgroundColor: const Color(0xFF1E1E1E),
                      colorText: Colors.white,
                    );
                  },
                  child: Icon(Icons.copy_rounded,
                      color: Colors.white.withValues(alpha: 0.3), size: 16.sp),
                ),
              ],
            ),
          ),

          // Narrator
          if (hadith.narrator.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 0),
              child: Text(
                hadith.narrator,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 12.sp,
                  fontStyle: FontStyle.italic,
                  color: Colors.white.withValues(alpha: 0.5),
                  height: 1.5,
                ),
              ),
            ),

          // Arabic text
          if (hadith.textArabic.isNotEmpty)
            Container(
              width: double.infinity,
              margin: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 0),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                hadith.textArabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 17.sp,
                  color: Colors.white.withValues(alpha: 0.9),
                  height: 2.0,
                ),
              ),
            ),

          // English text
          if (hadith.textEnglish.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 0),
              child: Text(
                '"${hadith.textEnglish}"',
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 13.sp,
                  color: Colors.white.withValues(alpha: 0.75),
                  height: 1.7,
                ),
              ),
            ),

          // Reference
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 12.h),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'reference_label'.trParams({'ref': hadith.reference}),
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 11.sp,
                  color: Colors.white.withValues(alpha: 0.3),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color bg, Color border, Color textColor) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'SF Pro',
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildLoadMoreButton() {
    return Obx(() => Padding(
      padding: EdgeInsets.symmetric(vertical: 16.h),
      child: Center(
        child: controller.isLoadingHadiths.value
            ? const CircularProgressIndicator(color: AppColors.primaryGold)
            : GestureDetector(
                onTap: () => controller.loadMore(),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                        color: AppColors.primaryGold.withValues(alpha: 0.4), width: 1.w),
                  ),
                  child: Text(
                    'load_more'.tr,
                    style: TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryGold,
                    ),
                  ),
                ),
              ),
      ),
    ));
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off_rounded,
              color: Colors.white.withValues(alpha: 0.35), size: 52.sp),
          SizedBox(height: 16.h),
          Text(
            'could_not_load_hadiths'.tr,
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(height: 8.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 48.w),
            child: Text(
              'check_internet_retry'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'SF Pro',
                fontSize: 13.sp,
                color: Colors.white.withValues(alpha: 0.4),
                height: 1.6,
              ),
            ),
          ),
          SizedBox(height: 24.h),
          GestureDetector(
            onTap: () => controller.retry(),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: AppColors.primaryGold,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                'retry'.tr,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
