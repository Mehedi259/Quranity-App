import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:quranity/features/splash_screen/onboarding_controller.dart';

class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OnboardingController>(
      () => OnboardingController(),
      fenix: true,
    );
    debugPrint('✅ OnboardingBinding: OnboardingController initialized');
  }
}