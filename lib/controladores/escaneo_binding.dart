import 'package:get/get.dart';

import 'package:nutrifoto/controladores/escaneo_controller.dart';

class EscaneoBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => EscaneoController());
}
