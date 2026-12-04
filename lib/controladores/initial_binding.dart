import 'package:get/get.dart';

import 'package:nutrifoto/helpers_db/plato_repository.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';
import 'package:nutrifoto/utilidades/asistente_nutricional_service.dart';
import 'package:nutrifoto/utilidades/clasificador_service.dart';

/// Dependencias que viven durante toda la app.
class InitialBinding extends Bindings {
  InitialBinding(this.clasificador);

  /// IA predictiva: el modelo TFLite real, o ClasificadorNoDisponible si no se
  /// pudo cargar (se decide en main.dart con ClasificadorService.crear()).
  final ClasificadorService clasificador;

  @override
  void dependencies() {
    Get.put(SesionController(), permanent: true);
    Get.put(UsuarioRepository(), permanent: true);
    Get.put(PlatoRepository(), permanent: true);
    Get.put(RegistroRepository(), permanent: true);

    Get.put<ClasificadorService>(clasificador, permanent: true);

    // IA generativa: por ahora con plantillas locales (funciona sin internet).
    Get.put(AsistenteNutricionalService(), permanent: true);
  }
}
