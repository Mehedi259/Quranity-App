import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_constants.dart';
import '../../core/services/api_service.dart';
import '../../widgets/custom_navigation_bar.dart';
import '../../widgets/reusable_gradient.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// AllShortsScreen — grid thumbnail picker for shorts.
// ═══════════════════════════════════════════════════════════════════════════════
class AllShortsScreen extends StatefulWidget {
  const AllShortsScreen({super.key});

  @override
  State<AllShortsScreen> createState() => _AllShortsScreenState();
}

class _AllShortsScreenState extends State<AllShortsScreen> {
  final _items = <_ShortGridItem>[];
  bool _loading = true;
  bool _isFetching = false;
  String? _errorMessageKey;

  bool _isSearchExpanded = false;
  String _searchQuery = '';

  List<_ShortGridItem> get _filteredItems {
    if (_searchQuery.isEmpty) return _items;
    final q = _searchQuery.toLowerCase();
    return _items.where((i) => i.title.toLowerCase().contains(q)).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadShorts();
  }

  void _handleBack() {
    if (Get.key.currentState?.canPop() ?? false) {
      Get.back();
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }

  Future<void> _loadShorts({bool showLoader = true}) async {
    if (_isFetching) return;
    _isFetching = true;

    if (showLoader && mounted) {
      setState(() {
        _loading = true;
        _errorMessageKey = null;
      });
    }

    try {
      final api = Get.find<ApiService>();
      final dynamic response = await api.get(
        ApiConstants.videos,
        queryParameters: {'keyword': 'short'},
      );

      List<dynamic> rawList = [];
      if (response is List) {
        rawList = response;
      } else if (response is Map<String, dynamic>) {
        if (response['data'] is List) {
          rawList = response['data'] as List;
        } else if (response['results'] is List) {
          rawList = response['results'] as List;
        }
      }

      final list = rawList
          .whereType<Map>()
          .map((e) => _ShortGridItem.fromJson(Map<String, dynamic>.from(e)))
          .where((v) => v.id.isNotEmpty && v.isShort)
          .toList();

      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(list);
        _loading = false;
        _errorMessageKey = null;
      });
    } catch (e) {
      debugPrint('❌ [AllShortsScreen] Failed to load: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessageKey = 'failed_to_load_videos';
      });
    } finally {
      _isFetching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SafeArea(
                top: false,
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomNavbar(),
    );
  }

  Widget _buildHeader() {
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (_isSearchExpanded) {
                      setState(() {
                        _isSearchExpanded = false;
                        _searchQuery = '';
                      });
                    } else {
                      _handleBack();
                    }
                  },
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.primaryGold),
                  iconSize: 18.sp,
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
                    child: _isSearchExpanded
                        ? _buildSearchField(key: const ValueKey('search'))
                        : Text(
                            'shorts_videos_title'.tr,
                            key: const ValueKey('title'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryGold,
                              fontWeight: FontWeight.w700,
                              fontSize: 18.sp,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),
                if (!_isSearchExpanded)
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _isSearchExpanded = true;
                      });
                    },
                    icon: Icon(Icons.search,
                        color: AppColors.primaryGold, size: 24.sp),
                  )
                else
                  SizedBox(width: 48.w),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField({Key? key}) {
    return Container(
      key: key,
      height: 38.h,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryGold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(19.r),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.3)),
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
          contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        ),
        onChanged: (val) {
          setState(() {
            _searchQuery = val;
          });
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return _buildSkeletonLoader();

    if (_errorMessageKey != null) {
      return _ShortsErrorState(
        message: _errorMessageKey!.tr,
        onRetry: _loadShorts,
      );
    }

    if (_filteredItems.isEmpty) {
      if (_searchQuery.isNotEmpty) {
        return Center(
          child: Text(
            'no_results_found'.tr,
            style: TextStyle(color: Colors.white54, fontSize: 14.sp),
          ),
        );
      }
      return Center(
        child: Text(
          'no_videos_available'.tr,
          style: const TextStyle(color: Colors.white70),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primaryGold,
      backgroundColor: const Color(0xFF1A1A1A),
      onRefresh: () => _loadShorts(showLoader: false),
      child: MasonryGridView.count(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8),
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        itemCount: _filteredItems.length,
        itemBuilder: (_, index) => _buildGridTile(_filteredItems[index]),
      ),
    );
  }

  Widget _buildGridTile(_ShortGridItem item) {
    return AspectRatio(
      aspectRatio: item.aspectRatio,
      child: GestureDetector(
        onTap: () => Get.toNamed(
          AppRoutes.shortsPlayer,
          arguments: {
            'initialVideoId': item.id,
            'initialVideoJson': item.rawJson,
          },
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              item.thumbnail.isEmpty
                  ? Container(color: Colors.white10)
                  : CachedNetworkImage(
                imageUrl: item.thumbnail,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(
                  color: const Color(0xFF1E1C1A),
                  child: const Icon(Icons.broken_image,
                      color: Colors.white24),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonLoader() {
    return MasonryGridView.count(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      crossAxisCount: 3,
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      itemCount: 15,
      itemBuilder: (_, index) {
        // Vary heights to look like real content.
        final ratio = switch (index % 3) {
          0 => 0.56,
          1 => 1.0,
          _ => 0.8,
        };
        return AspectRatio(
          aspectRatio: ratio,
          child: Shimmer.fromColors(
            baseColor: Colors.white.withValues(alpha: 0.10),
            highlightColor: Colors.white.withValues(alpha: 0.20),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Error state
// ═══════════════════════════════════════════════════════════════════════════════
class _ShortsErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function({bool showLoader}) onRetry;

  const _ShortsErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white54, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => onRetry(),
              icon: const Icon(Icons.refresh),
              label: Text('retry'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Data model
// ═══════════════════════════════════════════════════════════════════════════════
class _ShortGridItem {
  final String id;
  final String thumbnail;
  final String videoType;
  final double? width;
  final double? height;
  final String title;
  final Map<String, dynamic> rawJson;

  const _ShortGridItem({
    required this.id,
    required this.thumbnail,
    required this.videoType,
    required this.title,
    required this.rawJson,
    this.width,
    this.height,
  });

  bool get isShort {
    final t = videoType.toLowerCase();
    return t == 'short' || t == 'shorts';
  }

  double get aspectRatio {
    final w = width;
    final h = height;
    if (w != null && h != null && w > 0 && h > 0) {
      return (w / h).clamp(0.4, 1.8);
    }
    return 9 / 16; // default portrait
  }

  factory _ShortGridItem.fromJson(Map<String, dynamic> json) {
    return _ShortGridItem(
      id: (json['id'] ?? '').toString(),
      thumbnail: (json['thumbnail'] ?? '').toString(),
      videoType: (json['video_type'] ?? '').toString().toLowerCase(),
      title: (json['title'] ?? json['video_title'] ?? '').toString(),
      rawJson: json,
      width: _toDouble(
          json['width'] ?? json['video_width'] ?? json['thumbnail_width']),
      height: _toDouble(
          json['height'] ?? json['video_height'] ?? json['thumbnail_height']),
    );
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }
}
