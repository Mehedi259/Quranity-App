import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import '../../core/services/onboarding_service.dart';

class OnboardingController extends GetxController {
  late PageController pageController;
  final RxInt currentPage = 0.obs;

  // Onboarding Data
  final List<Map<String, String>> pages = [
    {
      'image': 'assets/images/onboarding1.gif',
      'title': 'onboarding1_title',
      'description': 'onboarding1_desc',
    },
    {
      'image': 'assets/images/onboarding2.gif',
      'title': 'onboarding2_title',
      'description': 'onboarding2_desc',
    },
    {
      'image': 'assets/images/onboarding3last.gif',
      'title': 'onboarding3_title',
      'description': 'onboarding3_desc',
    },
  ];

  @override
  void onInit() {
    super.onInit();
    pageController = PageController();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  void onPageChanged(int index) {
    currentPage.value = index;
  }

  Future<void> nextPage() async {
    if (currentPage.value < pages.length - 1) {
      pageController.animateToPage(
        currentPage.value + 1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      try {
        await Get.find<OnboardingService>().setOnboardingComplete();
      } catch (_) {}
      Get.offAllNamed(AppRoutes.registrationScreen);
    }
  }

  Future<void> skipToEnd() async {
    try {
      await Get.find<OnboardingService>().setOnboardingComplete();
    } catch (_) {}
    Get.offAllNamed(AppRoutes.registrationScreen);
  }

  bool get isLastPage => currentPage.value == pages.length - 1;
  bool get showSkipButton => !isLastPage;
}