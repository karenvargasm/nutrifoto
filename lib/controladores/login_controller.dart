import 'package:get/get.dart';

import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';
import 'package:nutrifoto/modelos/usuario.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

class LoginController extends GetxController {
  final _usuarios = Get.find<UsuarioRepository>();
  final _sesion = Get.find<SesionController>();

  final perfiles = <Usuario>[].obs;
  final cargando = true.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    cargarPerfiles();
  }

  Future<void> cargarPerfiles() async {
    cargando.value = true;
    error.value = null;
    try {
      perfiles.assignAll(await _usuarios.todos());
    } catch (e) {
      error.value = 'No se pudieron cargar los perfiles: $e';
    } finally {
      cargando.value = false;
    }
  }

  void seleccionar(Usuario perfil) {
    _sesion.iniciar(perfil);
    Get.offAllNamed(Routes.menu);
  }

  void crearPerfil() => Get.toNamed(Routes.onboarding);
}
