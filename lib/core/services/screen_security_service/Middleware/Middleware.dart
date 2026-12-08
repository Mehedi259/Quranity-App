import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../screen_security_service.dart';


class SecurityMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    Get.find<ScreenSecurityService>().enableProtection();
    return null;
  }
}


/**
 * GetPage(
    name: '/payment',
    page: () => const PaymentScreen(),
    binding: PaymentBinding(),
    middlewares: [SecurityMiddleware()],  // Auto security!
    ),**/