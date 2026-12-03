import 'package:get/get.dart';

import 'package:nutrifoto/helpers_db/plato_repository.dart';
import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/utilidades/dataset_assets.dart';

/// Pestaña "Dataset": los platos (clases) que el modelo reconoce y sus imágenes.
class CatalogoController extends GetxController {
  final _platos = Get.find<PlatoRepository>();

  final todos = <Plato>[].obs;
  final imagenes = <String, List<String>>{}.obs; // muestras dentro de la app
  final totales = <String, int>{}.obs; // imágenes en la carpeta dataset/
  final busqueda = ''.obs;
  final soloFritos = false.obs;
  final cargando = true.obs;

  List<Plato> get filtrados {
    final q = busqueda.value.trim().toLowerCase();
    return todos.where((p) {
      final coincide = q.isEmpty || p.nombre.toLowerCase().contains(q);
      return coincide && (!soloFritos.value || p.esFrito);
    }).toList();
  }

  int get totalFritos => todos.where((p) => p.esFrito).length;
  int get totalImagenesDataset => totales.values.fold(0, (s, n) => s + n);
  int get totalMuestras => imagenes.values.fold(0, (s, l) => s + l.length);
  int get clasesConImagenes =>
      todos.where((p) => (totales[p.clave] ?? 0) > 0).length;

  List<String> imagenesDe(String clave) => imagenes[clave] ?? const [];
  int totalDe(String clave) => totales[clave] ?? imagenesDe(clave).length;

  @override
  void onInit() {
    super.onInit();
    cargar();
  }

  Future<void> cargar() async {
    cargando.value = true;
    todos.assignAll(await _platos.todos());
    imagenes.assignAll(await DatasetAssets.imagenes());
    totales.assignAll(await DatasetAssets.totales());
    cargando.value = false;
  }

  void buscar(String texto) => busqueda.value = texto;
  void alternarFritos() => soloFritos.toggle();
}
