import 'package:get/get.dart';
import '../screen_security_service.dart';


class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // GetxService — always  alive 
    Get.put(ScreenSecurityService(), permanent: true);


  }
}