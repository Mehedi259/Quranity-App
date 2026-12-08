import 'package:get/get.dart';
import 'shorts_controller.dart';

/// FIXED:
/// - আগে প্রতিবার ShortsScreen খুললে Get.delete() করা হতো → সব pool/cache নষ্ট
/// - এখন controller একবারই তৈরি হয় এবং app চলাকালীন জীবিত থাকে
/// - ফলে AllShortsScreen → ShortsScreen navigate করলে feed re-fetch হয় না
/// - video pool ও precache সব intact থাকে → fast playback
class ShortsBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ShortsController>()) {
      Get.put<ShortsController>(
        ShortsController(),
        permanent: true, // app lifetime পর্যন্ত জীবিত থাকবে
      );
    }
    // ⛔ Get.delete() আর নেই — এটাই সবচেয়ে বড় performance fix
  }
}