import 'package:get/get.dart';

import 'login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    // fenix: true → controller is re-created automatically every time
    // the route is pushed, even after it was previously deleted.
    Get.lazyPut<LoginController>(() => LoginController(), fenix: true);
  }
}
