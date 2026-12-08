import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';

import '../../core/services/onboarding_service.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _handleNavigation();
  }

  Future<void> _handleNavigation() async {
    try {
      debugPrint('🚀 Starting navigation logic');

      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;

      final authService = Get.find<AuthService>();
      final onboardingService = Get.find<OnboardingService>();

      if (authService.isLoggedIn.value) {
        debugPrint('➡️ Navigating to HOME');
        await Get.offAllNamed(AppRoutes.home);
        return;
      }

      final hasCompletedOnboarding = await onboardingService
          .isOnboardingComplete()
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () {
              debugPrint('⚠️ Onboarding check timeout');
              return false;
            },
          );
      if (!mounted) return;

      if (!hasCompletedOnboarding) {
        debugPrint('➡️ Navigating to GET STARTED');
        await Get.offAllNamed(AppRoutes.getStarted);
        return;
      }

      debugPrint('➡️ Navigating to REGISTRATION');
      await Get.offAllNamed(AppRoutes.registrationScreen);
    } catch (e, stackTrace) {
      debugPrint('❌ Navigation error: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        await Get.offAllNamed(AppRoutes.getStarted);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF000000),
        child: Center(
          child: Image.asset(
            'assets/animations/logoanimation.gif',
            width: 220,
            height: 195,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}