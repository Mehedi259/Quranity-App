import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/widgets/custom_button.dart';
import 'package:quranity/features/splash_screen/onboarding_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late OnboardingController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OnboardingController>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final page in controller.pages) {
      precacheImage(AssetImage(page['image']!), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Stack(
        children: [
          PageView.builder(
            controller: controller.pageController,
            onPageChanged: controller.onPageChanged,
            itemCount: controller.pages.length,
            itemBuilder: (context, index) {
              return _OnboardingPage(data: controller.pages[index]);
            },
          ),
          // Skip button
          Obx(
            () => controller.showSkipButton
                ? SafeArea(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 16, right: 20),
                        child: GestureDetector(
                          onTap: controller.skipToEnd,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color:
                                    Colors.white.withValues(alpha: 0.15),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              'skip'.tr,
                              style: const TextStyle(
                                fontFamily: 'SF Pro Display',
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatefulWidget {
  final Map<String, String> data;
  const _OnboardingPage({required this.data});

  @override
  State<_OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<_OnboardingPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = Get.find<OnboardingController>();
    final screenHeight = MediaQuery.of(context).size.height;
    final gifHeight = screenHeight * 0.70;
    const cardRadius = 32.0;

    return Stack(
      children: [
        // GIF — top 70%
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: gifHeight,
          child: Image.asset(
            widget.data['image']!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        ),

        // Bottom card — overlaps GIF by cardRadius px for smooth join
        Positioned(
          top: gifHeight - cardRadius,
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF14100A),
                  Color(0xFF0A0A0A),
                ],
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(cardRadius),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  // Gold handle
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 10),
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  const Spacer(),

                  // Title
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Text(
                      widget.data['title']!.tr,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontSize: 22,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Description
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      widget.data['description']!.tr,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'SF Pro',
                        fontSize: 13,
                        color: Color(0xFF9E9E9E),
                        fontWeight: FontWeight.w400,
                        height: 1.55,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Page indicators
                  SmoothPageIndicator(
                    controller: controller.pageController,
                    count: controller.pages.length,
                    effect: const ExpandingDotsEffect(
                      activeDotColor: AppColors.indicatorActiveColor,
                      dotColor: Color(0xFF3A3A3A),
                      dotHeight: 6,
                      dotWidth: 20,
                      expansionFactor: 2.5,
                      spacing: 8,
                      radius: 10,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Obx(
                      () => CustomButton(
                        text: controller.isLastPage
                            ? 'get_started_btn'.tr
                            : 'continue'.tr,
                        color: AppColors.buttonColor,
                        onPressed: controller.nextPage,
                        suffixIcon: Icons.arrow_forward,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
