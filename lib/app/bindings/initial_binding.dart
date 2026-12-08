import 'package:get/get.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';

import '../../core/services/onboarding_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthService>(() => AuthService(), fenix: true);
    Get.lazyPut<OnboardingService>(() => OnboardingService(), fenix: true);
  }
}

