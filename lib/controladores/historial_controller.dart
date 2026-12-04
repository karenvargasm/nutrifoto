import 'package:get/get.dart';

import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/utilidades/asistente_nutricional_service.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

class HistorialController extends GetxController {
  final _registros = Get.find<RegistroRepository>();
  final _sesion = Get.find<SesionController>();
  final _asistente = Get.find<AsistenteNutricionalService>();

  final registros = <RegistroComida>[].obs;
  final kcalPorDia = <DateTime, int>{}.obs; // últimos 7 días
  final resumen = ''.obs;
  final meta = 2000.obs;

  @override
  void onInit() {
    super.onInit();
    cargar();
  }

  Future<void> cargar() async {
    final usuario = _sesion.perfil.value;
    if (usuario?.id == null) {
      Get.offAllNamed(Routes.login);
      return;
    }
    final hoy = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day)
        .subtract(const Duration(days: 6));
    final fin =
        DateTime(hoy.year, hoy.month, hoy.day).add(const Duration(days: 1));
    final lista = await _registros.entreFechas(
      inicio,
      fin,
      usuarioId: usuario!.id!,
    );
    registros.assignAll(lista);

    final mapa = <DateTime, int>{
      for (var i = 0; i < 7; i++) inicio.add(Duration(days: i)): 0
    };
    for (final r in lista) {
      final d = DateTime(r.fechaHora.year, r.fechaHora.month, r.fechaHora.day);
      mapa[d] = (mapa[d] ?? 0) + r.kcalTotal;
    }
    kcalPorDia.assignAll(mapa);

    meta.value = usuario.metaKcal;
    resumen.value = _asistente.resumenSemanal(lista, usuario);
  }
}
