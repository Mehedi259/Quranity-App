import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/widgets/custom_navigation_bar.dart';
import 'package:video_player/video_player.dart';

import 'info_dialog_for_shorts.dart';
import 'route_observer.dart';
import 'shorts_controller.dart';

class ShortsScreen extends StatefulWidget {
  const ShortsScreen({super.key});

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen>
    with WidgetsBindingObserver, RouteAware {
  late ShortsController controller;
  late PageController _pageController;
  Worker? _indexWorker;

  bool _isRouteObserverSubscribed = false;
  String? _routeInitialVideoId;

  static const int _infiniteScrollMultiplier = 10000;
  int _currentPageViewIndex = 0;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ShortsController>();

    final args = Get.arguments;
    if (args is Map) {
      final id = args['initialVideoId']?.toString().trim() ?? '';
      if (id.isNotEmpty) _routeInitialVideoId = id;
    }

    WidgetsBinding.instance.addObserver(this);

    if (_routeInitialVideoId != null && controller.videos.isNotEmpty) {
      final idx = controller.videos.indexWhere(
        (v) => v.id == _routeInitialVideoId,
      );
      if (idx >= 0) {
        controller.currentVideoIndex.value = idx;
      }
    }

    final initialVideoIndex = controller.currentVideoIndex.value;
    _currentPageViewIndex = _infiniteScrollMultiplier + initialVideoIndex;
    _pageController = PageController(initialPage: _currentPageViewIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prepareInitialPlayback();
    });

    _indexWorker = ever<int>(controller.currentVideoIndex, (idx) {
      try {
        if (!_pageController.hasClients) return;
        if (controller.videos.isEmpty) return;
        if (idx < 0 || idx >= controller.videos.length) return;
        final count = controller.videos.length;
        final actualVideoIndex = _currentPageViewIndex % count;
        if (actualVideoIndex != idx) {
          _currentPageViewIndex = (_currentPageViewIndex ~/ count) * count + idx;
          _pageController.jumpToPage(_currentPageViewIndex);
        }
      } catch (e) {
        debugPrint('❌ [ShortsScreen] indexWorker: $e');
      }
    });
  }

  void _syncPageToCurrentIndex() {
    try {
      if (!_pageController.hasClients || controller.videos.isEmpty) return;
      final count = controller.videos.length;
      final target = controller.currentVideoIndex.value.clamp(0, count - 1);
      final currentActualIndex = _currentPageViewIndex % count;
      if (currentActualIndex != target) {
        _currentPageViewIndex = (_currentPageViewIndex ~/ count) * count + target;
        _pageController.jumpToPage(_currentPageViewIndex);
      }
    } catch (e) {
      debugPrint('❌ [ShortsScreen] _syncPageToCurrentIndex: $e');
    }
  }

  Future<void> _prepareInitialPlayback() async {
    await controller.ensureShortsReadyAndPlay(
      initialVideoId: _routeInitialVideoId,
    );
    if (!mounted) return;
    _syncPageToCurrentIndex();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isRouteObserverSubscribed) return;
    try {
      final route = ModalRoute.of(context);
      if (route is PageRoute<dynamic>) {
        appRouteObserver.subscribe(this, route);
        _isRouteObserverSubscribed = true;
      }
      controller.isScreenVisible.value = true;
    } catch (e) {
      debugPrint('❌ [ShortsScreen] didChangeDependencies: $e');
    }
  }

  @override
  void didPushNext() {
    try {
      controller.isScreenVisible.value = false;
      controller.pauseVideo();
    } catch (e) {
      debugPrint('❌ [ShortsScreen] didPushNext: $e');
    }
  }

  @override
  void didPopNext() {
    try {
      controller.isScreenVisible.value = true;
      if (mounted) {
        controller.ensureShortsReadyAndPlay().then((_) {
          if (!mounted) return;
          _syncPageToCurrentIndex();
        }).catchError((e) {
          debugPrint('❌ [ShortsScreen] didPopNext ensureReady: $e');
        });
      }
    } catch (e) {
      debugPrint('❌ [ShortsScreen] didPopNext: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    try {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.inactive) {
        controller.isScreenVisible.value = false;
        controller.pauseVideo();
      } else if (state == AppLifecycleState.resumed) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          controller.isScreenVisible.value = true;
          controller.ensureShortsReadyAndPlay().then((_) {
            if (!mounted) return;
            _syncPageToCurrentIndex();
          }).catchError((e) {
            debugPrint('❌ [ShortsScreen] lifecycle resume: $e');
          });
        }
      }
    } catch (e) {
      debugPrint('❌ [ShortsScreen] didChangeAppLifecycleState: $e');
    }
  }

  @override
  void dispose() {
    try { controller.isScreenVisible.value = false; } catch (_) {}
    try { controller.pauseVideo(); } catch (_) {}
    try {
      if (_isRouteObserverSubscribed) {
        appRouteObserver.unsubscribe(this);
        _isRouteObserverSubscribed = false;
      }
    } catch (_) {}
    try { WidgetsBinding.instance.removeObserver(this); } catch (_) {}
    try { _indexWorker?.dispose(); } catch (_) {}
    try { _pageController.dispose(); } catch (_) {}
    super.dispose();
  }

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
      backgroundColor: Colors.black,
      extendBody: true,
      extendBodyBehindAppBar: true,
      body: Obx(() {
        final showInitialLoader = controller.videos.isEmpty &&
            (controller.isFeedLoading.value || controller.isLoading.value);

        if (showInitialLoader) {
          return const _FullScreenLoader();
        }

        if (controller.videos.isEmpty) {
          final errorKey = controller.loadError.value;
          if (errorKey != null) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off_rounded,
                        color: AppColors.primaryGold, size: 64.sp),
                    SizedBox(height: 16.h),
                    Text(
                      errorKey.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 24.h),
                    ElevatedButton(
                      onPressed: () => controller.ensureShortsReadyAndPlay(
                          forceRefresh: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGold,
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.symmetric(
                            horizontal: 24.w, vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                      child: Text(
                        'try_again'.tr,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.videocam_off_rounded,
                    color: Colors.white38, size: 64.sp),
                SizedBox(height: 16.h),
                Text(
                  'no_videos_available'.tr,
                  style: TextStyle(color: Colors.white54, fontSize: 16.sp),
                ),
              ],
            ),
          );
        }

        final count = controller.videos.length;
        if (count == 0) return const _FullScreenLoader();

        return Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              onPageChanged: (pageViewIndex) {
                _currentPageViewIndex = pageViewIndex;
                final actualIndex = pageViewIndex % count;
                controller.onPageChanged(actualIndex);
              },
              itemBuilder: (_, pageViewIndex) {
                final actualIndex = pageViewIndex % count;
                if (actualIndex < 0 ||
                    actualIndex >= controller.videos.length) {
                  return const SizedBox.shrink();
                }
                return _VideoPage(actualIndex);
              },
            ),
            _buildTopBar(),
          ],
        );
      }),
      bottomNavigationBar: const CustomNavbar(),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.5),
              Colors.transparent,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 48.h,
            child: Center(
              child: Text(
                'for_you'.tr,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Per-video buffering / loading spinner ─────────────────────────────────────
class _ShortsLoader extends StatelessWidget {
  const _ShortsLoader();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 44,
      height: 44,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGold),
      ),
    );
  }
}

// ── Full-screen loader ────────────────────────────────────────────────────────
class _FullScreenLoader extends StatelessWidget {
  const _FullScreenLoader();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: const Center(
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGold),
        ),
      ),
    );
  }
}

// ── Single Video Page ─────────────────────────────────────────────────────────
class _VideoPage extends StatelessWidget {
  final int index;
  const _VideoPage(this.index);

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ShortsController>();

    if (index < 0 || index >= c.videos.length) {
      return const SizedBox.shrink();
    }

    final video = c.videos[index];

    return Obx(() {
      final isCurrent = c.currentVideoIndex.value == index;
      final playing = c.isPlaying.value;
      final init = c.isVideoInitialized.value;
      final buffering = c.isBuffering.value;
      final loading = c.isLoading.value;
      final locked = c.isVideoLockedByQuota(video.id.toString());

      return Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: c.togglePlayPause,
            onDoubleTap: () {
              if (c.videoController != null && c.isVideoInitialized.value) {
                final current = c.currentPosition.value;
                final total = c.totalDuration.value;
                final newPos = current + const Duration(seconds: 10);
                if (newPos < total) {
                  c.seekTo(newPos.inMilliseconds / total.inMilliseconds);
                }
              }
            },
            child: Container(
              color: Colors.black,
              // FIX: init parameter সরানো হয়েছে — _VideoSurface নিজেই Obx দিয়ে reactive
              child: _VideoSurface(isCurrent: isCurrent, video: video),
            ),
          ),
          // FIX: isCurrent হলেই loader দেখাবে — যতক্ষণ video init না হবে বা buffer হবে
          if (isCurrent && (loading || buffering || !init))
            const Center(child: _ShortsLoader()),
          if (isCurrent && init && !playing && !buffering && !loading)
            Center(
              child: Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.play_arrow_rounded,
                    color: AppColors.primaryGold, size: 44.sp),
              ),
            ),
          if (isCurrent &&
              !init &&
              !loading &&
              !buffering &&
              c.loadError.value != null &&
              !locked)
            _VideoErrorOverlay(
              errorKey: c.loadError.value!,
              onRetry: c.retryCurrentVideo,
            ),
          // FIX: গ্রেডিয়েন্ট + টাইটেল/ডাউনলোড এখন isCurrent হলেই দেখাবে —
          // ভিডিও init হওয়ার জন্য আর অপেক্ষা করতে হবে না।
          // সিকবার শুধু video init হলেই দেখানো হবে (কারণ এটার controller লাগে)।
          if (isCurrent) ...[
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 260.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            if (init)
              Builder(builder: (_) {
                final vc = c.videoController;
                if (vc == null) return const SizedBox.shrink();
                return Positioned(
                  bottom: 75.h,
                  left: 16.w,
                  right: 16.w,
                  child: _ShortsSeekBar(
                    key: ObjectKey(vc),
                    shortsController: c,
                    videoController: vc,
                  ),
                );
              }),
            Positioned(
              bottom: 112.h,
              left: 0,
              right: 0,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 17.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: _InfoSection(video: video)),
                    SizedBox(width: 12.w),
                    const _DownloadButton(),
                  ],
                ),
              ),
            ),
          ],
          if (locked)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: c.showUpgradeDialogIfNeeded,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.45),
                  alignment: Alignment.center,
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 24.w),
                    padding: EdgeInsets.symmetric(
                        horizontal: 16.w, vertical: 14.h),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Text(
                      'free_users_limit_with_count'.trParams({
                        'count': '${c.freeVideoLimit}',
                        'period': 'shorts_daily'.tr,
                      }),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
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

// ── Video surface ─────────────────────────────────────────────────────────────
// FIX: Obx দিয়ে wrap করা হয়েছে যাতে currentVideoIndex বা isVideoInitialized
// change হলে এই widget rebuild হয় এবং সঠিক (latest) controller পায়।
// এটাই double audio bug এর primary fix।
class _VideoSurface extends StatelessWidget {
  final bool isCurrent;
  final VideoModel video;

  const _VideoSurface({
    required this.isCurrent,
    required this.video,
  });

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ShortsController>();

    return Obx(() {
      // Reactive dependencies — এগুলো change হলে widget rebuild হবে
      // এবং নতুন/সঠিক videoController পাবে
      final init = c.isVideoInitialized.value;
      // ignore: unused_local_variable — reactive dependency হিসেবে দরকার
      final _ = c.currentVideoIndex.value;

      // Non-current page এর VideoPlayer render করা হবে না।
      // এটাই নিশ্চিত করে যে শুধু active video টাই audio produce করে।
      if (!isCurrent) return Container(color: Colors.black);

      final vc = c.videoController;
      final videoReady = init && vc != null && vc.value.isInitialized;

      if (!videoReady) return Container(color: Colors.black);

      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: vc.value.size.width > 0 ? vc.value.size.width : 9.0,
            height: vc.value.size.height > 0 ? vc.value.size.height : 16.0,
            child: VideoPlayer(vc),
          ),
        ),
      );
    });
  }
}

// ── Info section ──────────────────────────────────────────────────────────────
class _InfoSection extends StatelessWidget {
  final VideoModel video;
  const _InfoSection({required this.video});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 32.w,
              height: 32.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.4),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/background/logo-quranity.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(Icons.mosque,
                      color: AppColors.primaryGold, size: 18.sp),
                ),
              ),
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                video.channelName,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: 5.w),
            GestureDetector(
              onTap: () => muslimAiDialogForShorts(context),
              child: Icon(
                Icons.info_outline,
                color: Colors.grey,
                size: 16.sp,
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Row(
          children: [
            Flexible(
              child: Text(
                video.description,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w400,
                    height: 1.4),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Download button ───────────────────────────────────────────────────────────
class _DownloadButton extends StatelessWidget {
  const _DownloadButton();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ShortsController>();
    return Obx(() {
      final busy = c.isDownloading.value;
      return GestureDetector(
        onTap: busy ? null : c.downloadCurrentVisibleVideo,
        child: Container(
          width: 44.w,
          height: 44.w,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            shape: BoxShape.circle,
          ),
          child: busy
              ? Padding(
                  padding: EdgeInsets.all(12.w),
                  child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white)),
                )
              : Icon(Icons.download_rounded,
                  color: AppColors.primaryGold, size: 24.sp),
        ),
      );
    });
  }
}

// ── Seek bar ──────────────────────────────────────────────────────────────────
class _ShortsSeekBar extends StatefulWidget {
  final ShortsController shortsController;
  final VideoPlayerController videoController;

  const _ShortsSeekBar({
    super.key,
    required this.shortsController,
    required this.videoController,
  });

  @override
  State<_ShortsSeekBar> createState() => _ShortsSeekBarState();
}

class _ShortsSeekBarState extends State<_ShortsSeekBar> {
  double? _dragValue;
  bool _dragging = false;

  VideoPlayerController get _vc => widget.videoController;
  ShortsController get _sc => widget.shortsController;

  double _progress() {
    if (!_vc.value.isInitialized) return 0.0;
    final total = _vc.value.duration.inMilliseconds;
    if (total == 0) return 0.0;
    return (_vc.value.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  double _bufferedFraction(VideoPlayerValue value) {
    if (!value.isInitialized || value.buffered.isEmpty) return 0.0;
    final total = value.duration.inMilliseconds;
    if (total == 0) return 0.0;
    final maxEnd = value.buffered
        .map((r) => r.end.inMilliseconds)
        .reduce((a, b) => a > b ? a : b);
    return (maxEnd / total).clamp(0.0, 1.0);
  }

  void _dragStart(DragStartDetails d, double w) {
    if (!mounted || w <= 0) return;
    _dragging = true;
    final v = (d.localPosition.dx / w).clamp(0.0, 1.0);
    setState(() => _dragValue = v);
    _sc.onSeekStart();
  }

  void _dragUpdate(DragUpdateDetails d, double w) {
    if (!mounted || !_dragging || w <= 0) return;
    final v = (d.localPosition.dx / w).clamp(0.0, 1.0);
    setState(() => _dragValue = v);
  }

  void _tapDown(TapDownDetails d, double w) {
    if (!mounted || w <= 0) return;
    final v = (d.localPosition.dx / w).clamp(0.0, 1.0);
    setState(() {
      _dragValue = v;
      _dragging = true;
    });
    _sc.onSeekStart();
  }

  Future<void> _finish([dynamic _]) async {
    if (!mounted) return;
    if (!_dragging && !_sc.isSeeking.value) return;
    _dragging = false;
    final p = _dragValue ?? _progress();
    setState(() => _dragValue = null);
    await _sc.onSeekEnd(p);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _vc,
      builder: (_, value, __) {
        if (!value.isInitialized) return const SizedBox.shrink();

        final total = value.duration.inMilliseconds;
        final raw = total == 0 ? 0.0 : value.position.inMilliseconds / total;
        final p = (_dragValue ?? raw).clamp(0.0, 1.0);
        final bf = _bufferedFraction(value);

        return SizedBox(
          height: 44.h,
          child: LayoutBuilder(
            builder: (_, box) {
              final w = math.max(box.maxWidth, 1.0);
              final thumbR = _dragging ? 10.0.w : 7.0.w;
              final maxLeft = math.max(0.0, w - thumbR * 2);

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _tapDown(d, w),
                onTapUp: _finish,
                onTapCancel: _finish,
                onHorizontalDragStart: (d) => _dragStart(d, w),
                onHorizontalDragUpdate: (d) => _dragUpdate(d, w),
                onHorizontalDragEnd: _finish,
                onHorizontalDragCancel: _finish,
                child: Center(
                  child: SizedBox(
                    height: 24.h,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        Positioned.fill(
                          child: Center(
                            child: Container(
                              height: _dragging ? 4.h : 3.h,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(3.r),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              height: _dragging ? 4.h : 3.h,
                              width: (w * bf).clamp(0.0, w),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(3.r),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              height: _dragging ? 4.h : 3.h,
                              width: (w * p).clamp(0.0, w),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGold,
                                borderRadius: BorderRadius.circular(3.r),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: (w * p - thumbR).clamp(0.0, maxLeft),
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 60),
                              width: thumbR * 2,
                              height: thumbR * 2,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ── Premium Video Error Overlay ───────────────────────────────────────────────
class _VideoErrorOverlay extends StatelessWidget {
  final String errorKey;
  final VoidCallback onRetry;

  const _VideoErrorOverlay({
    required this.errorKey,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isServerError = errorKey == 'server_error';
    final accentColor = isServerError ? Colors.redAccent : AppColors.primaryGold;

    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isServerError) ...[
                  Icon(Icons.cloud_off_rounded,
                      color: accentColor, size: 48.sp),
                  SizedBox(height: 12.h),
                  Text(
                    'server_error'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    'server_error_desc'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12.sp,
                    ),
                  ),
                ] else ...[
                  Icon(Icons.error_outline_rounded,
                      color: accentColor, size: 48.sp),
                  SizedBox(height: 16.h),
                  Text(
                    errorKey.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                SizedBox(height: 20.h),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, color: Colors.black),
                  label: Text(
                    'retry'.tr,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                        horizontal: 20.w, vertical: 10.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}