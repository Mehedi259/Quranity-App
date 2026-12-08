
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/config/app_config.dart';
import 'package:quranity/features/settings/account/subscription_screen/subscription_controller.dart';
import 'package:quranity/widgets/custom_navigation_bar.dart';
import '../../widgets/reusable_gradient.dart';
import 'info_dialog.dart';

class MuslimAIScreen extends StatelessWidget {
  const MuslimAIScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      _buildCategoryGrid(),
                      const SizedBox(height: 130), // Space for bottom button + label
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildBottomButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: CustomNavbar(),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left side: Qalam AI title + subtitle + info icon
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'kalam_ai'.tr,
                      style: const TextStyle(
                        color: Color(0xFFBE9751),
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'SF Pro',
                      ),
                    ),
                    const SizedBox(width: 5),
                    GestureDetector(
                      onTap: () {
                        muslimAiDialog(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: const Icon(
                          Icons.info_outline,
                          color: Colors.grey,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'kalam_ai_subtitle'.tr,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'SF Pro',
                  ),
                ),
              ],
            ),
          ),

          // Right side: Plan badge
          _buildPlanBadge(),
        ],
      ),
    );
  }

  Widget _buildPlanBadge() {
    if (!AppConfig.kSubscriptionEnabled) {
      return Text(
        'free'.tr,
        style: const TextStyle(
          color: Color(0xFFFFB800),
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: 'SF Pro',
        ),
      );
    }

    if (!Get.isRegistered<SubscriptionController>()) {
      return _StaticPlanBadge();
    }

    final subCtrl = Get.find<SubscriptionController>();
    return Obx(() {
      final isPremium = subCtrl.hasActiveSubscription.value;

      return Container(
        decoration: const BoxDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              isPremium ? 'premium_plan'.tr : 'free_plan'.tr,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w500,
                fontFamily: 'SF Pro',
              ),
            ),
            Text(
              isPremium ? 'unlimited'.tr : 'free_plan'.tr,
              style: TextStyle(
                color: isPremium
                    ? AppColors.primaryGoldLight
                    : const Color(0xFFFFB800),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFamily: 'SF Pro',
              ),
            ),
          ],
        ),
      );
    });
  }


  Widget _buildCategoryGrid() {
    final categories = _getCategories();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount:  2,
        crossAxisSpacing: 10,
        mainAxisSpacing:  10,
        childAspectRatio: 1.2,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        return CategoryCard(category: categories[index]);
      },
    );
  }

  List<CategoryModel> _getCategories() {
    return [
      CategoryModel(
        title: 'wisdom'.tr,
        subtitle: 'wisdom_subtitle'.tr,
        imagePath: 'assets/images/ask_images/kalamai6.png',
        svgIcon: 'assets/icons/MuslimAIView.svg',
        iconBgColor: const Color(0xFF00BC7D),
        perspective: 'wisdom',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF393732), Color(0xFF48443E)],
        ),
      ),
      CategoryModel(
        title: 'challenges'.tr,
        subtitle: 'challenges_subtitle'.tr,
        imagePath: 'assets/images/ask_images/kalamai2.png',
        svgIcon: 'assets/icons/MuslimAI1.svg',
        iconBgColor: const Color(0xFF2B7FFF),
        perspective: 'challenges',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF393732), Color(0xFF48443E)],
        ),
      ),
      CategoryModel(
        title: 'spirituality'.tr,
        subtitle: 'spirituality_subtitle'.tr,
        imagePath: 'assets/images/ask_images/kalamai3.png',
        svgIcon: 'assets/icons/MuslimAI2.svg',
        iconBgColor: const Color(0xFFFF2056),
        perspective: 'spiritual',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF302F2D), Color(0xFF423F39)],
        ),
      ),
      CategoryModel(
        title: 'character'.tr,
        subtitle: 'character_subtitle'.tr,
        imagePath: 'assets/images/ask_images/kalamai4.png',
        svgIcon: 'assets/icons/MuslimAI3.svg',
        iconBgColor: const Color(0xFF8E51FF),
        perspective: 'character',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF302F2D), Color(0xFF423F39)],
        ),
      ),
      CategoryModel(
        title: 'knowledge'.tr,
        subtitle: 'knowledge_subtitle'.tr,
        imagePath: 'assets/images/ask_images/kalamai5.png',
        svgIcon: 'assets/icons/MuslimAI4.svg',
        iconBgColor: const Color(0xFFBF954A),
        perspective: 'knowledge',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF252525), Color(0xFF2C2B2A)],
        ),
      ),
      CategoryModel(
        title: 'relationship'.tr,
        subtitle: 'relationship_subtitle'.tr,
        imagePath: 'assets/images/ask_images/kalamai.png',
        svgIcon: 'assets/icons/MuslimAi5.svg',
        iconBgColor: const Color(0xFF71717B),
        perspective: 'relationships',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF252525), Color(0xFF2C2B2A)],
        ),
      ),
    ];
  }

  Widget _buildBottomButton() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── "Powered by Quranity" label ──────────────────────────────
        Text(
          'powered_by_quranity'.tr,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFD4A843),
            fontSize: 14,
            fontWeight: FontWeight.w400,
            fontStyle: FontStyle.normal,
            fontFamily: 'SF Pro',
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 10),
        // ── Gold "Ask Qalam" button ───────────────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFBE9751),
                Color(0xFFB7A688),
                Color(0xFFBE9751),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.medGrey.withValues(alpha: 0.9),
                blurRadius: 30,
                spreadRadius: 1,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 30,
                spreadRadius: -20,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Get.toNamed(AppRoutes.chat, arguments: {'perspective': 'general'});
              },
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.auto_awesome, size: 20, color: Colors.black),
                    const SizedBox(width: 10),
                    Text(
                      'ask_qalam'.tr,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                        fontFamily: 'SF Pro',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// CATEGORY CARD WIDGET
// ============================================================================

class CategoryCard extends StatefulWidget {
  final CategoryModel category;

  const CategoryCard({super.key, required this.category});

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Get.toNamed(AppRoutes.chat, arguments: {'perspective': widget.category.perspective});
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: widget.category.gradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            children: [
              // ── Background decorative image — top right ───────────────
              Positioned(
                top: -10,
                right: -10,
                child: Opacity(
                  opacity: 0.55,
                  child: Image.asset(
                    widget.category.imagePath,
                    width: 110,
                    height: 110,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),

              // ── Foreground content ────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SVG icon — has its own rounded gradient background built-in
                    SvgPicture.asset(
                      widget.category.svgIcon,
                      width: 40,
                      height: 40,
                    ),

                    const Spacer(),

                    // Title
                    Text(
                      widget.category.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'SF Pro',
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 3),

                    // Subtitle
                    Text(
                      widget.category.subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        fontFamily: 'SF Pro',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

// ============================================================================
// CATEGORY MODEL
// ============================================================================

class CategoryModel {
  final String title;
  final String subtitle;
  final String imagePath;
  final String svgIcon;
  final Color iconBgColor;
  final Gradient gradient;
  final String perspective;

  const CategoryModel({
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.svgIcon,
    required this.iconBgColor,
    required this.gradient,
    required this.perspective,
  });
}

// Static fallback badge shown before SubscriptionController is registered
class _StaticPlanBadge extends StatelessWidget {
  const _StaticPlanBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Text(
            'Free Plan',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              fontFamily: 'SF Pro',
            ),
          ),
          const Text(
            'Free',
            style: TextStyle(
              color: Color(0xFFFFB800),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFamily: 'SF Pro',
            ),
          ),
        ],
      ),
    );
  }
}
