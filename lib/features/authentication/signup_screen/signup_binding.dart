import 'package:get/get.dart';
import 'package:quranity/features/authentication/signup_screen/signup_controller.dart';

class SignupBinding extends Bindings {
  @override
  void dependencies() {
    // fenix: false → controller is NOT recreated while UI is still mounted,
    // which prevents the "TextEditingController used after dispose" crash.
    Get.lazyPut<SignupController>(() => SignupController());
  }
}