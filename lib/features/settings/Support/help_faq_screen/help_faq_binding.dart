import 'package:get/get.dart';
import 'faq_controller.dart';

class HelpFaqBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HelpFaqController>(() => HelpFaqController());
  }
}

