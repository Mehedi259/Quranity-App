import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/custom_navigation_bar.dart';
import '../../widgets/reusable_gradient.dart';
import 'stories_controller.dart';

class StoriesScreen extends GetView<StoriesController> {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: _TopBar(),
      body: GradientBackground(
        child: SafeArea(
          top: false,
          child: Obx(() {
            // ── Loading ─────────────────────────────────────────────────────
            if (controller.isSeriesLoading.value) {
              return const _ListSkeleton();
            }

            // ── Error ────────────────────────────────────────────────────────
            if (controller.hasError.value && controller.lectureSeries.isEmpty) {
              return _ErrorState(onRetry: controller.fetchLectureSeries);
            }

            final items     = controller.filteredLectureSeries;
            final hasSearch = controller.searchQuery.value.isNotEmpty;

            // ── Empty ─────────────────────────────────────────────────────────
            if (items.isEmpty) {
              if (hasSearch) {
                return _NoSearchResults(query: controller.searchQuery.value);
              }
              return _EmptyState(onRefresh: controller.fetchLectureSeries);
            }

            // ── Content ──────────────────────────────────────────────────────
            return RefreshIndicator(
              color: AppColors.primaryGold,
              backgroundColor: const Color(0xFF1A1A1A),
              onRefresh: controller.fetchLectureSeries,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 56.h + 8.h,
                  bottom: 110.h,
                  left: 16.w,
                  right: 16.w,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) => _SeriesCard(
                  series: items[i],
                  isPremium: controller.isPremiumUser.value,
                ),
              ),
            );
          }),
        ),
      ),
      bottomNavigationBar: const CustomNavbar(),
    );
  }
}

// ── App Bar ───────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  @override
  Size get preferredSize => Size.fromHeight(56.h);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF11100E),
            const Color(0xFF11100E).withValues(alpha: 0.0),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56.h,
          child: Obx(() {
            final c        = Get.find<StoriesController>();
            final isSearch = c.isSearchExpanded.value;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () {
                    if (isSearch) {
                      c.isSearchExpanded.value = false;
                      c.searchQuery.value      = '';
                    } else {
                      Get.offAllNamed(AppRoutes.home);
                    }
                  },
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.primaryGold, size: 18.sp),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.05, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: isSearch
                        ? _buildSearchField(c, key: const ValueKey('search'))
                        : Text(
                            'video_stories_title'.tr,
                            key: const ValueKey('title'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryGold,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),
                if (!isSearch)
                  IconButton(
                    onPressed: () => c.isSearchExpanded.value = true,
                    icon: Icon(Icons.search,
                        color: AppColors.primaryGold, size: 24.sp),
                  )
                else
                  SizedBox(width: 48.w),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildSearchField(StoriesController c, {Key? key}) {
    return Container(
      key: key,
      height: 38.h,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryGold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(19.r),
        border:
            Border.all(color: AppColors.primaryGold.withValues(alpha: 0.3)),
      ),
      child: TextField(
        autofocus: true,
        cursorColor: AppColors.primaryGold,
        cursorHeight: 17.h,
        style: TextStyle(color: Colors.white, fontSize: 13.sp, height: 1.2),
        decoration: InputDecoration(
          hintText: 'search_title_hint'.tr,
          hintStyle:
              TextStyle(color: Colors.white38, fontSize: 13.sp, height: 1.2),
          border: InputBorder.none,
          isDense: true,
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        ),
        onChanged: (val) => c.searchQuery.value = val,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SERIES CARD
// ═══════════════════════════════════════════════════════════════════════════════
class _SeriesCard extends StatefulWidget {
  final LectureSeriesModel series;
  final bool isPremium;
  const _SeriesCard({required this.series, required this.isPremium});

  @override
  State<_SeriesCard> createState() => _SeriesCardState();
}

class _SeriesCardState extends State<_SeriesCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.0,
      upperBound: 1.0,
      value: 1.0,
    );
    _scaleAnim = Tween<double>(begin: 0.97, end: 1.0).animate(
      CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  void _onTapDown(_) => _scaleCtrl.reverse();
  void _onTapUp(_)   => _scaleCtrl.forward();
  void _onTapCancel() => _scaleCtrl.forward();

  void _navigate() => Get.toNamed(
        AppRoutes.videoDetails,
        arguments: {'series': widget.series},
      );

  @override
  Widget build(BuildContext context) {
    final series     = widget.series;
    final thumb      = _resolveThumb(series);
    final partCount = series.parts.length;
    final desc      = series.description.trim();

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp:   _onTapUp,
      onTapCancel: _onTapCancel,
      onTap:     _navigate,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Container(
          margin: EdgeInsets.only(bottom: 20.h),
          decoration: BoxDecoration(
            color: const Color(0xFF181614),
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Thumbnail ────────────────────────────────────────────────
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft:  Radius.circular(18.r),
                    topRight: Radius.circular(18.r),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _ThumbImage(url: thumb),

                      // Gradient scrim
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.75),
                              ],
                              stops: const [0.4, 1.0],
                            ),
                          ),
                        ),
                      ),

                      // Play button
                      Center(
                        child: Container(
                          width: 54.w,
                          height: 54.w,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.55),
                            border: Border.all(
                              color: AppColors.primaryGold,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: AppColors.primaryGold,
                            size: 30.sp,
                          ),
                        ),
                      ),

                      // Episode count — bottom right
                      if (partCount > 0)
                        Positioned(
                          bottom: 10.h,
                          right: 10.w,
                          child: _Badge(
                            icon: Icons.video_library_rounded,
                            label:
                                '$partCount ${partCount == 1 ? 'ep_suffix'.tr : 'eps_suffix'.tr}',
                          ),
                        ),

                    ],
                  ),
                ),
              ),

              // ── Info ─────────────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      series.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        letterSpacing: 0.15,
                      ),
                    ),

                    if (desc.isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(
                        desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.50),
                          fontSize: 12.sp,
                          height: 1.45,
                        ),
                      ),
                    ],

                    SizedBox(height: 12.h),

                    // Action row
                    Row(
                      children: [
                        // Watch button
                        Expanded(
                          child: Container(
                            height: 40.h,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primaryGold,
                                  AppColors.primaryGoldLight,
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(10.r),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryGold
                                      .withValues(alpha: 0.28),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.play_circle_filled_rounded,
                                    color: Colors.black, size: 17.sp),
                                SizedBox(width: 6.w),
                                Text(
                                  'watch_now'.tr,
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(width: 10.w),

                        // Chevron info button
                        Container(
                          width: 40.h,
                          height: 40.h,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10),
                            ),
                          ),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white38,
                            size: 22.sp,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _resolveThumb(LectureSeriesModel series) {
    if (series.thumbnail.isNotEmpty) return series.thumbnail;
    if (series.parts.isNotEmpty &&
        series.parts.first.video.thumbnail.isNotEmpty) {
      return series.parts.first.video.thumbnail;
    }
    return '';
  }
}

// ── Small overlay badges ──────────────────────────────────────────────────────
class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Badge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 11.sp),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}


// ── Thumbnail image ───────────────────────────────────────────────────────────
class _ThumbImage extends StatelessWidget {
  final String url;
  const _ThumbImage({required this.url});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF201E1B), Color(0xFF111010)],
          ),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(color: const Color(0xFF1C1A18)),
      errorWidget: (_, __, ___) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF201E1B), Color(0xFF111010)],
          ),
        ),
      ),
    );
  }
}

// ── Loading skeleton ──────────────────────────────────────────────────────────
class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 56.h + 8.h,
        bottom: 110.h,
        left: 16.w,
        right: 16.w,
      ),
      itemCount: 4,
      itemBuilder: (_, __) => Container(
        margin: EdgeInsets.only(bottom: 20.h),
        child: Shimmer.fromColors(
          baseColor: Colors.white.withValues(alpha: 0.07),
          highlightColor: Colors.white.withValues(alpha: 0.14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail skeleton
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft:  Radius.circular(18.r),
                      topRight: Radius.circular(18.r),
                    ),
                  ),
                ),
              ),
              // Info skeleton
              Container(
                padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
                decoration: BoxDecoration(
                  color: const Color(0xFF181614),
                  borderRadius: BorderRadius.only(
                    bottomLeft:  Radius.circular(18.r),
                    bottomRight: Radius.circular(18.r),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 15.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Container(
                      width: 180.w,
                      height: 12.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Container(
                      width: double.infinity,
                      height: 40.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Error state ───────────────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  final Future<void> Function() onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withValues(alpha: 0.1),
              ),
              child: Icon(Icons.wifi_off_rounded,
                  color: Colors.red.withValues(alpha: 0.7), size: 32.sp),
            ),
            SizedBox(height: 16.h),
            Text(
              'failed_to_load_videos'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8.h),
            Text(
              'check_internet_retry'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white30, fontSize: 12.sp),
            ),
            SizedBox(height: 24.h),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 28.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded,
                        color: Colors.black, size: 16.sp),
                    SizedBox(width: 8.w),
                    Text('retry'.tr,
                        style: TextStyle(
                            color: Colors.black,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final Future<void> Function() onRefresh;
  const _EmptyState({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.videocam_off_rounded,
              color: Colors.white24, size: 60.sp),
          SizedBox(height: 16.h),
          Text(
            'no_videos_available'.tr,
            style: TextStyle(color: Colors.white38, fontSize: 15.sp),
          ),
          SizedBox(height: 24.h),
          GestureDetector(
            onTap: onRefresh,
            child: Container(
              padding:
                  EdgeInsets.symmetric(horizontal: 24.w, vertical: 11.h),
              decoration: BoxDecoration(
                color: AppColors.primaryGold,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded,
                      color: Colors.black, size: 16.sp),
                  SizedBox(width: 6.w),
                  Text('retry'.tr,
                      style: TextStyle(
                          color: Colors.black,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── No search results ─────────────────────────────────────────────────────────
class _NoSearchResults extends StatelessWidget {
  final String query;
  const _NoSearchResults({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, color: Colors.white24, size: 52.sp),
          SizedBox(height: 14.h),
          Text(
            'no_stories_found'.tr,
            style: TextStyle(
                color: Colors.white54,
                fontSize: 15.sp,
                fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 6.h),
          Text(
            '"$query"',
            style: TextStyle(
                color: Colors.white24,
                fontSize: 13.sp,
                fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}
