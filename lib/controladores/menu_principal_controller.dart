import 'package:get/get.dart';
import 'package:nutrifoto/controladores/catalogo_controller.dart';
import 'package:nutrifoto/controladores/historial_controller.dart';
import 'package:nutrifoto/controladores/home_controller.dart';

/// Controla la pestaña activa del menú principal.
class MenuPrincipalController extends GetxController {
  final indice = 0.obs;

  void cambiar(int i) {
    indice.value = i;
    if (i == 0) Get.find<HomeController>().cargar();
    if (i == 2) Get.find<HistorialController>().cargar();
  }
}

/// Registra los controladores de las 3 pestañas del menú.
class MenuPrincipalBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => MenuPrincipalController());
    Get.lazyPut(() => HomeController());
    Get.lazyPut(() => CatalogoController());
    Get.lazyPut(() => HistorialController());
  }
}
