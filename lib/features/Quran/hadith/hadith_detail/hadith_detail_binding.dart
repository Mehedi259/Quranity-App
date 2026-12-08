import 'package:get/get.dart';
import 'hadith_detail_controller.dart';

class HadithDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HadithDetailController>(() => HadithDetailController());
  }
}

