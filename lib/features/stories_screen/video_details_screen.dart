import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../core/config/app_config.dart';
import '../../widgets/reusable_gradient.dart';
import 'stories_controller.dart';

// ─────────────────────────────────────────────────────────────────────────────
// VideoDetailsScreen
// Receives: Get.arguments = { 'series': LectureSeriesModel }
// ─────────────────────────────────────────────────────────────────────────────
class VideoDetailsScreen extends StatelessWidget {
  const VideoDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    if (args == null || args['series'] == null) {
      return const _InvalidArgsScreen();
    }
    final LectureSeriesModel series = args['series'] as LectureSeriesModel;
    final ctrl = Get.find<StoriesController>();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor:           Colors.transparent,
        statusBarIconBrightness:  Brightness.light,
        statusBarBrightness:      Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0C0C0C),
      body: GradientBackground(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Collapsible Banner ────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 240.h,
              pinned: true,
              backgroundColor: const Color(0xFF0C0C0C),
              leading: _BackButton(),
              flexibleSpace: FlexibleSpaceBar(
                background: _BannerThumbnail(series: series),
                collapseMode: CollapseMode.parallax,
              ),
            ),

            // ── Body ──────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 20.h),
                  _TitleSection(series: series),
                  SizedBox(height: 20.h),
                  _ActionButtons(series: series, ctrl: ctrl),
                  SizedBox(height: 28.h),
                  Obx(() => _PartsSectionHeader(
                        count: series.parts.length,
                        isPremium: ctrl.isPremiumUser.value,
                      )),
                  SizedBox(height: 12.h),
                  Obx(() => _PartsList(
                        series:    series,
                        ctrl:      ctrl,
                        isPremium: ctrl.isPremiumUser.value,
                      )),
                  SizedBox(height: 40.h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Invalid args fallback ─────────────────────────────────────────────────────
class _InvalidArgsScreen extends StatelessWidget {
  const _InvalidArgsScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C0C0C),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded,
                color: Colors.white24, size: 52.sp),
            SizedBox(height: 14.h),
            Text('video_not_found'.tr,
                style: TextStyle(color: Colors.white38, fontSize: 15.sp)),
            SizedBox(height: 20.h),
            GestureDetector(
              onTap: () => Get.back(),
              child: Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 24.w, vertical: 11.h),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text('go_back'.tr,
                    style: TextStyle(
                        color: Colors.black,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Back Button ───────────────────────────────────────────────────────────────
class _BackButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(8.r),
      child: GestureDetector(
        onTap: () => Get.back(),
        child: Container(
          width: 36.w,
          height: 36.w,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black54,
          ),
          child: Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 16.sp),
        ),
      ),
    );
  }
}

// ── Banner Thumbnail ──────────────────────────────────────────────────────────
class _BannerThumbnail extends StatelessWidget {
  final LectureSeriesModel series;
  const _BannerThumbnail({required this.series});

  @override
  Widget build(BuildContext context) {
    final thumb = series.thumbnail;
    return Stack(
      fit: StackFit.expand,
      children: [
        thumb.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: thumb,
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    Container(color: const Color(0xFF1A1A1A)),
                errorWidget: (_, __, ___) => _PlaceholderBanner(),
              )
            : _PlaceholderBanner(),

        // Gradient scrim
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.20),
                  Colors.black.withValues(alpha: 0.80),
                ],
                stops: const [0.3, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlaceholderBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1A1A1A),
      child: Center(
        child: Icon(Icons.movie_rounded, color: Colors.white12, size: 52.sp),
      ),
    );
  }
}

// ── Title ─────────────────────────────────────────────────────────────────────
class _TitleSection extends StatelessWidget {
  final LectureSeriesModel series;
  const _TitleSection({required this.series});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      child: Text(
        series.title,
        style: TextStyle(
          color: Colors.white,
          fontSize: 20.sp,
          fontWeight: FontWeight.w800,
          height: 1.25,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ── Action Buttons ────────────────────────────────────────────────────────────
class _ActionButtons extends StatefulWidget {
  final LectureSeriesModel series;
  final StoriesController ctrl;
  const _ActionButtons({required this.series, required this.ctrl});

  @override
  State<_ActionButtons> createState() => _ActionButtonsState();
}

class _ActionButtonsState extends State<_ActionButtons> {
  bool _isDescriptionExpanded = false;

  @override
  Widget build(BuildContext context) {
    final series     = widget.series;
    final ctrl       = widget.ctrl;
    final hasMain    = series.hasPlayableVideo;
    final hasTrailer = series.hasTrailerVideo;
    final desc       = series.description.trim().isNotEmpty
        ? series.description.trim()
        : (series.parts.isNotEmpty
            ? series.parts.first.video.description.trim()
            : '');
    final canToggle = desc.length > 140;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      child: Column(
        children: [
          Obx(() => _PremiumButton(
            enabled: hasMain,
            isPremium: ctrl.isPremiumUser.value,
            onTap: hasMain ? () => ctrl.openMainVideo(series) : null,
          )),
          SizedBox(height: 10.h),
          _TrailerButton(
            enabled: hasTrailer,
            onTap: hasTrailer ? () => ctrl.openTrailerVideo(series) : null,
          ),

          if (desc.isNotEmpty) ...[
            SizedBox(height: 16.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.07)),
              ),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${'description'.tr} :',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      desc,
                      maxLines: _isDescriptionExpanded ? null : 3,
                      overflow: _isDescriptionExpanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13.sp,
                        height: 1.5,
                      ),
                    ),
                    if (canToggle) ...[
                      SizedBox(height: 4.h),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => setState(
                              () => _isDescriptionExpanded = !_isDescriptionExpanded),
                          borderRadius: BorderRadius.circular(6.r),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 2.w, vertical: 4.h),
                            child: Text(
                              _isDescriptionExpanded
                                  ? 'see_less'.tr
                                  : 'see_more'.tr,
                              style: TextStyle(
                                color: AppColors.primaryGold,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PremiumButton extends StatelessWidget {
  final bool enabled;
  final bool isPremium;
  final VoidCallback? onTap;
  const _PremiumButton({
    this.enabled = true,
    this.isPremium = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool showLock = AppConfig.kSubscriptionEnabled && !isPremium;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        height: 50.h,
        decoration: BoxDecoration(
          gradient: enabled
              ? const LinearGradient(
                  colors: [AppColors.primaryGold, AppColors.primaryGoldLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: enabled ? null : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppColors.primaryGold.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
                enabled
                    ? (showLock ? Icons.lock_rounded : Icons.play_circle_rounded)
                    : Icons.lock_rounded,
                color: enabled ? Colors.black : Colors.white24,
                size: 20.sp),
            SizedBox(width: 8.w),
            Text(
              enabled
                  ? (showLock ? 'unlock_full_story'.tr : 'watch_now'.tr)
                  : 'premium_unavailable'.tr,
              style: TextStyle(
                color: enabled ? Colors.black : Colors.white24,
                fontSize: 14.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailerButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onTap;
  const _TrailerButton({required this.enabled, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 50.h,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: enabled
                ? AppColors.primaryGold.withValues(alpha: 0.60)
                : Colors.white.withValues(alpha: 0.15),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.movie_filter_outlined,
              color: enabled ? AppColors.primaryGold : Colors.white24,
              size: 18.sp,
            ),
            SizedBox(width: 8.w),
            Text(
              enabled ? 'watch_free_trailer'.tr : 'no_trailer_available'.tr,
              style: TextStyle(
                color: enabled ? AppColors.primaryGold : Colors.white24,
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Parts Section Header ──────────────────────────────────────────────────────
class _PartsSectionHeader extends StatelessWidget {
  final int count;
  final bool isPremium;
  const _PartsSectionHeader({required this.count, required this.isPremium});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      child: Row(
        children: [
          Container(
            width: 3.5.w,
            height: 20.h,
            decoration: BoxDecoration(
              color: AppColors.primaryGold,
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          SizedBox(width: 10.w),
          Text(
            'episodes_label'.tr,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            padding:
                EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                color: AppColors.primaryGold,
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
          if (AppConfig.kSubscriptionEnabled && !isPremium)
            Row(
              children: [
                Icon(Icons.lock_rounded,
                    color: Colors.white30, size: 12.sp),
                SizedBox(width: 4.w),
                Text(
                  'premium_only'.tr,
                  style: TextStyle(
                      color: Colors.white30, fontSize: 11.sp),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ── Parts List (direct-play, no selection state) ──────────────────────────────
class _PartsList extends StatelessWidget {
  final LectureSeriesModel series;
  final StoriesController ctrl;
  final bool isPremium;
  const _PartsList(
      {required this.series, required this.ctrl, required this.isPremium});

  @override
  Widget build(BuildContext context) {
    if (series.parts.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 24.h),
        child: Center(
          child: Text(
            'no_episodes_available'.tr,
            style: TextStyle(color: Colors.white38, fontSize: 14.sp),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      itemCount: series.parts.length,
      separatorBuilder: (_, __) => SizedBox(height: 10.h),
      itemBuilder: (_, index) {
        final part = series.parts[index];
        return _PartTile(
          key: ValueKey('part_${part.id}'),
          part: part,
          isPremium: isPremium,
          onTap: () => ctrl.openVideoWithPart(series, part),
        );
      },
    );
  }
}

// ── Part Tile (direct play on tap) ────────────────────────────────────────────
class _PartTile extends StatelessWidget {
  final SeriesPartModel part;
  final bool isPremium;
  final VoidCallback onTap;
  const _PartTile({
    super.key,
    required this.part,
    required this.isPremium,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final video    = part.video;
    final hasThumb = video.thumbnail.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Row(
          children: [
            // ── Thumbnail ───────────────────────────────────────────────
            ClipRRect(
              borderRadius:
                  BorderRadius.horizontal(left: Radius.circular(12.r)),
              child: SizedBox(
                width: 110.w,
                height: 70.h,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasThumb)
                      CachedNetworkImage(
                        imageUrl: video.thumbnail,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            Container(color: const Color(0xFF1A1A1A)),
                        errorWidget: (_, __, ___) => _NoThumbBg(),
                      )
                    else
                      _NoThumbBg(),

                    // Scrim
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(
                                  alpha: hasThumb ? 0.50 : 0.25),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Part number badge
                    Positioned(
                      bottom: 5.h,
                      left: 5.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 5.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGold,
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Text(
                          'ep_badge_format'.trParams(
                              {'number': part.partNumber.toString()}),
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 8.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    if (AppConfig.kSubscriptionEnabled && !isPremium)
                      Positioned.fill(
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.45),
                          child: Center(
                            child: Container(
                              padding: EdgeInsets.all(6.r),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.6),
                                border: Border.all(
                                    color: AppColors.primaryGold
                                        .withValues(alpha: 0.7),
                                    width: 1.2),
                              ),
                              child: Icon(
                                Icons.lock_rounded,
                                color: AppColors.primaryGold,
                                size: 14.sp,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Center(
                        child: Container(
                          width: hasThumb ? 26.w : 32.w,
                          height: hasThumb ? 26.w : 32.w,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasThumb
                                ? Colors.black.withValues(alpha: 0.50)
                                : AppColors.primaryGold
                                    .withValues(alpha: 0.92),
                            border: hasThumb
                                ? Border.all(
                                    color:
                                        Colors.white.withValues(alpha: 0.40),
                                    width: 1,
                                  )
                                : null,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: hasThumb ? Colors.white : Colors.black,
                            size: hasThumb ? 14.sp : 18.sp,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ── Info ────────────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Part label
                    Text(
                      'part_number_format'
                          .trParams({'number': part.partNumber.toString()}),
                      style: TextStyle(
                        color: AppColors.primaryGold,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    // Episode title
                    Text(
                      video.title.isNotEmpty
                          ? video.title
                          : 'episode_number_format'
                              .trParams(
                                  {'number': part.partNumber.toString()}),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    SizedBox(height: 5.h),
                    // Status hint
                    Row(
                      children: [
                        Icon(
                          (!AppConfig.kSubscriptionEnabled || isPremium)
                              ? Icons.play_arrow_rounded
                              : Icons.diamond_rounded,
                          color: (!AppConfig.kSubscriptionEnabled || isPremium)
                              ? Colors.white30
                              : AppColors.primaryGold.withValues(alpha: 0.8),
                          size: 11.sp,
                        ),
                        SizedBox(width: 3.w),
                        Text(
                          (!AppConfig.kSubscriptionEnabled || isPremium)
                              ? 'tap_to_play'.tr
                              : 'premium_required'.tr,
                          style: TextStyle(
                            color: (!AppConfig.kSubscriptionEnabled || isPremium)
                                ? Colors.white30
                                : AppColors.primaryGold.withValues(alpha: 0.8),
                            fontSize: 10.sp,
                            fontWeight: (!AppConfig.kSubscriptionEnabled || isPremium)
                                ? FontWeight.w400
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Arrow
            Padding(
              padding: EdgeInsets.only(right: 12.w),
              child: Icon(
                (!AppConfig.kSubscriptionEnabled || isPremium)
                    ? Icons.chevron_right_rounded
                    : Icons.lock_outline_rounded,
                color: (!AppConfig.kSubscriptionEnabled || isPremium)
                    ? Colors.white24
                    : AppColors.primaryGold.withValues(alpha: 0.5),
                size: 18.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoThumbBg extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E1C1A), Color(0xFF141210)],
        ),
      ),
    );
  }
}
