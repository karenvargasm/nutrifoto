import 'package:get/get.dart';

import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/utilidades/rutas.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/modelos/usuario.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';

class HomeController extends GetxController {
  final _usuarios = Get.find<UsuarioRepository>();
  final _registros = Get.find<RegistroRepository>();

  final usuario = Rxn<Usuario>();
  final registrosHoy = <RegistroComida>[].obs;
  final cargando = true.obs;

  int get kcalHoy => registrosHoy.fold(0, (s, r) => s + r.kcalTotal);
  int get meta => usuario.value?.metaKcal ?? 2000;
  int get kcalRestantes => meta - kcalHoy;
  double get progreso => (kcalHoy / meta).clamp(0.0, 1.0);

  @override
  void onInit() {
    super.onInit();
    cargar();
  }

  Future<void> cargar() async {
    cargando.value = true;
    usuario.value = await _usuarios.obtenerActual();
    registrosHoy.assignAll(await _registros.delDia(DateTime.now()));
    cargando.value = false;
  }

  /// Abre la cámara y, al volver con un registro guardado, refresca el día.
  Future<void> escanear() async {
    final guardado = await Get.toNamed(Routes.escaneo);
    if (guardado == true) await cargar();
  }

  /// Cambia a la pestaña "Semana" del menú principal.
  void verHistorial() => Get.find<MenuPrincipalController>().cambiar(2);
}
