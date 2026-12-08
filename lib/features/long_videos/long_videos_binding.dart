import 'package:get/get.dart';
import 'long_videos_controller.dart';

class LongVideosBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LongVideosController>(
      () => LongVideosController(),
      fenix: true,
    );
  }
}
