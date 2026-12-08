import 'package:get/get.dart';
import 'home_controller.dart';
import 'menu_drawer_Screen/menu_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    // permanent: true → controller stays alive across navigation,
    // onInit fires only once, in-memory cache is preserved.
    if (!Get.isRegistered<HomeController>()) {
      Get.put<HomeController>(HomeController(), permanent: true);
    }
    Get.lazyPut<MenuDrawerController>(() => MenuDrawerController(), fenix: true);
  }
}