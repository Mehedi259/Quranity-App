// ============================================================================
// HADITH LIST VIEW — matches screenshot design
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../app/theme/app_colors.dart';
import '../../../widgets/custom_navigation_bar.dart';
import '../../../widgets/reusable_gradient.dart';
import 'package:shimmer/shimmer.dart';
import 'hadith_collection_model.dart';
import 'hadith_list_controller.dart';

class HadithListView extends GetView<HadithListController> {
  const HadithListView({super.key});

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
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                      itemCount: 8,
                      separatorBuilder: (_, __) => SizedBox(height: 12.h),
                      itemBuilder: (_, __) => _buildSkeletonCard(),
                    );
                  }
                  return _buildCollectionList();
                }),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sahih Hadith',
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
                  'Read, Recite, Reflect',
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
          ),
          GestureDetector(
            onTap: () => controller.goToSaved(),
            child: Container(
              width: 40.w,
              height: 40.h,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Icon(Icons.bookmark_border, color: Colors.white, size: 22.sp),
            ),
          ),
        ],
      ),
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
            // Icon circle placeholder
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
                    width: 80.w,
                    height: 10.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ],
              ),
            ),
            // Right section (Arabic text placeholder)
            SizedBox(width: 8.w),
            Container(
              width: 60.w,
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

  Widget _buildTabBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: [
          Expanded(child: Obx(() => _buildTab(label: "Qur'an", isSelected: controller.selectedTab.value == 0, onTap: () => controller.changeTab(0)))),
          SizedBox(width: 12.w),
          Expanded(child: Obx(() => _buildTab(label: 'Hadith', isSelected: controller.selectedTab.value == 1, onTap: () => controller.changeTab(1)))),
        ],
      ),
    );
  }

  Widget _buildTab({required String label, required bool isSelected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44.h,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGold : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.white.withValues(alpha: 0.2),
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollectionList() {
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
      itemCount: controller.filteredCollections.length,
      separatorBuilder: (_, __) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        final collection = controller.filteredCollections[index];
        return Obx(() {
          // Gold border: last opened collection, or first item if none opened yet
          final lastId = controller.lastOpenedCollectionId.value;
          final isHighlighted = lastId == 0 ? index == 0 : lastId == collection.id;
          return _HadithCollectionCard(
            collection: collection,
            isSaved: controller.isCollectionSaved(collection.id),
            isHighlighted: isHighlighted,
            onTap: () => controller.navigateToCollection(collection),
            onSave: () => controller.toggleCollectionSave(collection),
          );
        });
      },
    );
  }
}

// ============================================================================
// HADITH COLLECTION CARD — matches screenshot
// ============================================================================

class _HadithCollectionCard extends StatelessWidget {
  final HadithCollection collection;
  final bool isSaved;
  final bool isHighlighted;
  final VoidCallback onTap;
  final VoidCallback onSave;

  const _HadithCollectionCard({
    required this.collection,
    required this.isSaved,
    required this.isHighlighted,
    required this.onTap,
    required this.onSave,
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isHighlighted
                ? color.withValues(alpha: 0.6)
                : color.withValues(alpha: 0.2),
            width: isHighlighted ? 1.5.w : 1.w,
          ),
        ),
        child: Row(
          children: [
            // Colored icon circle
            Container(
              width: 44.w,
              height: 44.h,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5.w),
              ),
              child: Center(
                child: Icon(Icons.book_rounded, color: color, size: 20.sp),
              ),
            ),
            SizedBox(width: 12.w),
            // Collection info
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
                      color: isHighlighted ? color : Colors.white,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    '${collection.totalHadiths} Hadiths  ·  Authentic',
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
            // Arabic name
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 80.w),
              child: Text(
                collection.nameArabic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: isHighlighted ? color : Colors.white,
                  height: 1.3,
                ),
              ),
            ),
            SizedBox(width: 6.w),
            // Save bookmark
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
            Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white.withValues(alpha: 0.3), size: 13.sp),
          ],
        ),
      ),
    );
  }
}