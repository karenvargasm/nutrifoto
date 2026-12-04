import 'package:get/get.dart';

import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/controladores/tema_controller.dart';
import 'package:nutrifoto/utilidades/rutas.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/modelos/usuario.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';

class HomeController extends GetxController {
  final _usuarios = Get.find<UsuarioRepository>();
  final _registros = Get.find<RegistroRepository>();
  final _sesion = Get.find<SesionController>();

  final usuario = Rxn<Usuario>();
  final registrosHoy = <RegistroComida>[].obs;
  final cargando = true.obs;

  int get kcalHoy => registrosHoy.fold(0, (s, r) => s + r.kcalTotal);
  int get meta => usuario.value?.metaKcal ?? 2000;
  int get kcalRestantes => meta - kcalHoy;
  double get progreso => meta <= 0 ? 0 : (kcalHoy / meta).clamp(0.0, 1.0);

  @override
  void onInit() {
    super.onInit();
    cargar();
  }

  Future<void> cargar() async {
    cargando.value = true;
    try {
      final perfil = _sesion.perfil.value;
      if (perfil == null || perfil.id == null) {
        Get.offAllNamed(Routes.login);
        return;
      }
      usuario.value = perfil;
      registrosHoy.assignAll(
          await _registros.delDia(DateTime.now(), usuarioId: perfil.id!));
    } finally {
      cargando.value = false;
    }
  }

  Future<bool> actualizarMeta(int nuevaMeta) async {
    final perfil = usuario.value;
    if (perfil?.id == null || nuevaMeta < 800 || nuevaMeta > 6000) {
      return false;
    }
    await _usuarios.actualizarMeta(perfil!.id!, nuevaMeta);
    final actualizado = perfil.copyWith(metaKcal: nuevaMeta);
    usuario.value = actualizado;
    _sesion.actualizar(actualizado);
    return true;
  }

  void cambiarPerfil() {
    _sesion.cerrar();
    Get.offAllNamed(Routes.login);
  }

  Future<void> alternarTema() => Get.find<TemaController>().alternar();

  /// Abre la cámara y, al volver con un registro guardado, refresca el día.
  Future<void> escanear() async {
    final guardado = await Get.toNamed(Routes.escaneo);
    if (guardado == true) await cargar();
  }

  /// Cambia a la pestaña "Semana" del menú principal.
  void verHistorial() => Get.find<MenuPrincipalController>().cambiar(2);
}
