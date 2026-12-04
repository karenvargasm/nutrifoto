import 'package:get/get.dart';

import 'package:nutrifoto/controladores/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => LoginController());
}
