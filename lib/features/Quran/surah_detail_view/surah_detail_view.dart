// ============================================================================
 // SURAH DETAIL VIEW — Quran mushaf-style reading screen
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/features/Quran/surah_detail_view/surah_detail_controller.dart';
import '../../../app/theme/app_colors.dart';
import '../../../widgets/reusable_gradient.dart';

class SurahDetailView extends GetView<SurahDetailController> {
  const SurahDetailView({super.key});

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
                  if (controller.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.primaryGold),
                    );
                  }
                  if (controller.errorMessage.value.isNotEmpty &&
                      controller.ayahs.isEmpty) {
                    return _buildErrorState();
                  }
                  return _buildReadingArea();
                }),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ── App Bar ──────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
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
          Expanded(
            child: Obx(() => Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    'Surah ${controller.surahName.value}  ·  Page ${controller.currentPage.value}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                )),
          ),
          SizedBox(width: 8.w),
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
                    controller.isSaved.value
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: controller.isSaved.value
                        ? AppColors.primaryGold
                        : Colors.white,
                    size: 18.sp,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  // ── Main Reading Area (Arabic text + vertical progress bar) ─────────────
  Widget _buildReadingArea() {
    return Stack(
      children: [
        // Scrollable Arabic content
        SingleChildScrollView(
          controller: controller.scrollController,
          padding: EdgeInsets.fromLTRB(20.w, 0, 36.w, 20.h),
          child: Column(
            children: [
              _buildBismillah(),
              SizedBox(height: 8.h),
              _buildContinuousArabicText(),
              SizedBox(height: 20.h),
              _buildTranslationSummary(),
              SizedBox(height: 8.h),
            ],
          ),
        ),
        // Vertical progress bar — right side
        Positioned(
          right: 8.w,
          top: 0,
          bottom: 0,
          child: _buildVerticalProgressBar(),
        ),
      ],
    );
  }

  // ── Bismillah ────────────────────────────────────────────────────────────
  Widget _buildBismillah() {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h, top: 8.h),
      child: Text(
        'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 26.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryGold,
          height: 2.2,
        ),
      ),
    );
  }

  // ── Continuous Arabic text with inline verse numbers ─────────────────────
  Widget _buildContinuousArabicText() {
    return Obx(() {
      if (controller.ayahs.isEmpty) return const SizedBox.shrink();

      final showTranslit = controller.showTransliteration.value;
      final playingIdx = controller.playingAyahIndex.value;

      final spans = <InlineSpan>[];

      for (int i = 0; i < controller.ayahs.length; i++) {
        final ayah = controller.ayahs[i];
        final isCurrentlyPlaying = playingIdx == i;

        // Arabic text span — gold if playing
        spans.add(TextSpan(
          text: '${ayah.textArabic} ',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 22.sp,
            fontWeight: FontWeight.w500,
            color: isCurrentlyPlaying ? AppColors.primaryGold : Colors.white,
            height: 2.2,
          ),
        ));

        // Inline verse number badge
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 3.w),
            child: _buildInlineVerseNumber(
              ayah.numberInSurah,
              isHighlighted: isCurrentlyPlaying,
            ),
          ),
        ));

        spans.add(const TextSpan(text: ' '));
      }

      return Column(
        children: [
          RichText(
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
            text: TextSpan(children: spans),
          ),
          if (showTranslit) ...[
            SizedBox(height: 16.h),
            _buildTransliterationText(),
          ],
        ],
      );
    });
  }

  // ── Inline verse number circle ────────────────────────────────────────────
  Widget _buildInlineVerseNumber(int number, {bool isHighlighted = false}) {
    return Container(
      width: 26.w,
      height: 26.h,
      decoration: BoxDecoration(
        color: isHighlighted ? AppColors.primaryGold : const Color(0xFFD14D72),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          _toArabicDigits(number),
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 11.sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            height: 1.1,
          ),
        ),
      ),
    );
  }

  // ── Transliteration block ─────────────────────────────────────────────────
  Widget _buildTransliterationText() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
            color: AppColors.primaryGold.withValues(alpha: 0.2), width: 1),
      ),
      child: Text(
        controller.ayahs
            .map((a) => '(${a.numberInSurah}) ${a.transliteration}')
            .join('  '),
        textAlign: TextAlign.left,
        style: TextStyle(
          fontFamily: 'SF Pro',
          fontSize: 13.sp,
          fontStyle: FontStyle.italic,
          color: Colors.white.withValues(alpha: 0.65),
          height: 1.8,
        ),
      ),
    );
  }

  // ── Translation summary (first few lines) ────────────────────────────────
  Widget _buildTranslationSummary() {
    return Obx(() {
      if (controller.ayahs.isEmpty) return const SizedBox.shrink();

      // Show translation of visible ayahs (first 3 or all if short)
      final visibleAyahs = controller.ayahs.take(3).toList();
      final summaryText = visibleAyahs
          .map((a) => '"${a.translationEnglish}"')
          .join('\n');

      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 10.h),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
                color: Colors.white.withValues(alpha: 0.1), width: 1),
          ),
        ),
        child: Text(
          summaryText,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'SF Pro',
            fontSize: 12.sp,
            fontWeight: FontWeight.w400,
            color: Colors.white.withValues(alpha: 0.55),
            height: 1.7,
          ),
        ),
      );
    });
  }

  // ── Vertical Progress Bar ─────────────────────────────────────────────────
  Widget _buildVerticalProgressBar() {
    return Obx(() {
      final progress = controller.readingProgress.value;
      return SizedBox(
        width: 4.w,
        child: Column(
          children: [
            Expanded(
              flex: (progress * 100).round().clamp(0, 100),
              child: Container(
                width: 4.w,
                decoration: BoxDecoration(
                  color: AppColors.primaryGold,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            if (progress < 1.0)
              Expanded(
                flex: ((1 - progress) * 100).round().clamp(0, 100),
                child: Container(
                  width: 4.w,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  // ── Bottom Navigation Bar ─────────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Previous ayah
          _buildBarIcon(
            icon: Icons.chevron_left_rounded,
            size: 28.sp,
            onTap: () => controller.scrollToPrevAyah(),
          ),

          // Transliteration toggle
          Obx(() => _buildBarIcon(
                icon: Icons.text_fields_rounded,
                size: 20.sp,
                onTap: () => controller.toggleTransliteration(),
                isActive: controller.showTransliteration.value,
              )),

          // Play / Pause button (center, larger)
          Obx(() {
            final loading = controller.isAudioLoading.value;
            final playing = controller.isPlaying.value;
            return GestureDetector(
              onTap: () => controller.togglePlayPause(),
              child: Container(
                width: 52.w,
                height: 52.h,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF8C00),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF8C00).withValues(alpha: 0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: loading
                    ? Padding(
                        padding: EdgeInsets.all(14.w),
                        child: const CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 30.sp,
                      ),
              ),
            );
          }),

          // Bookmark
          _buildBarIcon(
            icon: Icons.bookmark_border_rounded,
            size: 20.sp,
            onTap: () {},
          ),

          // Next ayah
          _buildBarIcon(
            icon: Icons.chevron_right_rounded,
            size: 28.sp,
            onTap: () => controller.scrollToNextAyah(),
          ),
        ],
      ),
    );
  }

  Widget _buildBarIcon({
    required IconData icon,
    required double size,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40.w,
        height: 40.h,
        alignment: Alignment.center,
        child: Icon(
          icon,
          color: isActive
              ? AppColors.primaryGold
              : Colors.white.withValues(alpha: 0.7),
          size: size,
        ),
      ),
    );
  }

  // ── Error State ───────────────────────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off_rounded,
              color: Colors.white.withValues(alpha: 0.4), size: 48.sp),
          SizedBox(height: 16.h),
          Text(
            'Failed to load Ayahs',
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 16.sp,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Check your internet connection',
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 13.sp,
              color: Colors.white.withValues(alpha: 0.4),
            ),
          ),
          SizedBox(height: 20.h),
          GestureDetector(
            onTap: () => controller.loadAyahs(),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.primaryGold,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                'Retry',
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

  // ── Helper: Convert to Arabic-Indic digits ────────────────────────────────
  String _toArabicDigits(int number) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return number.toString().split('').map((c) => d[int.parse(c)]).join();
  }
}