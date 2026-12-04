import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/helpers_db/plato_repository.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/utilidades/asistente_nutricional_service.dart';
import 'package:nutrifoto/utilidades/clasificador_service.dart';
import 'package:nutrifoto/utilidades/dataset_assets.dart';

/// Flujo: foto → clasificación → tabla de calorías → consejo → guardar.
class EscaneoController extends GetxController {
  final _clasificador = Get.find<ClasificadorService>();
  final _asistente = Get.find<AsistenteNutricionalService>();
  final _platos = Get.find<PlatoRepository>();
  final _registros = Get.find<RegistroRepository>();
  final _sesion = Get.find<SesionController>();
  final _picker = ImagePicker();

  final rutaFoto = RxnString();
  final analizando = false.obs;
  final predicciones = <(Plato, double)>[].obs; // top 3 ya cruzado con la BD
  final platoElegido = Rxn<Plato>();
  final confianzaElegida = 0.0.obs;
  final porciones = 1.0.obs;
  final tipoComida = 'almuerzo'.obs;
  final consejo = ''.obs;

  int _versionConsejo = 0;

  bool get modeloDisponible => _clasificador.disponible;
  String? get errorModelo => _clasificador.error;
  List<String> get clasesModelo => _clasificador.clases;
  int get kcalTotal =>
      ((platoElegido.value?.kcal ?? 0) * porciones.value).round();

  @override
  void onInit() {
    super.onInit();
    tipoComida.value = _tipoPorHora(DateTime.now().hour);
  }

  /// La cámara solo existe en Android / iOS; en Windows se elige un archivo.
  bool get puedeUsarCamara =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// La foto actual es una imagen de muestra del dataset (assets).
  bool get fotoEsDelDataset =>
      DatasetAssets.claseDeRuta(rutaFoto.value ?? '') != null;

  Future<void> tomarFoto(ImageSource origen) async {
    try {
      final foto = await _picker.pickImage(
          source: origen, maxWidth: 1024, imageQuality: 85);
      if (foto == null) return;
      rutaFoto.value = foto.path;
      await _analizar(foto.path);
    } catch (e) {
      Get.snackbar('No se pudo abrir la imagen', '$e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  /// Imágenes de muestra del dataset para probar el flujo sin cámara.
  Future<List<String>> fotosDelDataset() async {
    final mapa = await DatasetAssets.imagenes();
    return [for (final lista in mapa.values) ...lista];
  }

  Future<void> usarFotoDelDataset(String rutaAsset) async {
    rutaFoto.value = rutaAsset;
    await _analizar(rutaAsset);
  }

  void otraFoto() {
    _versionConsejo++;
    rutaFoto.value = null;
    predicciones.clear();
    platoElegido.value = null;
    consejo.value = '';
    porciones.value = 1.0;
  }

  Future<void> _analizar(String ruta) async {
    analizando.value = true;
    consejo.value = '';
    try {
      // 1) IA predictiva: ¿qué plato es?
      final resultado = await _clasificador.clasificar(ruta);
      // 2) Tabla fija: datos nutricionales de cada clase
      final lista = <(Plato, double)>[];
      for (final p in resultado) {
        final plato = await _platos.porClave(p.clave);
        if (plato != null) lista.add((plato, p.confianza));
      }
      predicciones.assignAll(lista);
      if (lista.isNotEmpty) await elegir(lista.first.$1, lista.first.$2);
    } catch (e) {
      predicciones.clear();
      platoElegido.value = null;
      Get.snackbar('No se pudo analizar', '$e',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      analizando.value = false;
    }
  }

  /// El usuario puede corregir la predicción tocando otra opción.
  Future<void> elegir(Plato plato, double confianza) async {
    platoElegido.value = plato;
    confianzaElegida.value = confianza;
    await _generarConsejo();
  }

  Future<void> cambiarPorciones(double valor) async {
    porciones.value = valor;
    await _generarConsejo();
  }

  // 3) Consejo local sobre el plato clasificado y las porciones elegidas.
  Future<void> _generarConsejo() async {
    final version = ++_versionConsejo;
    final usuario = _sesion.perfil.value;
    final plato = platoElegido.value;
    if (usuario?.id == null || plato == null) return;
    final porcionesElegidas = porciones.value;
    final hoy = await _registros.delDia(
      DateTime.now(),
      usuarioId: usuario!.id!,
    );
    final texto = await _asistente.generarConsejo(
      plato: plato,
      confianza: confianzaElegida.value,
      usuario: usuario,
      kcalConsumidasHoy: hoy.fold(0, (s, r) => s + r.kcalTotal),
      porciones: porcionesElegidas,
    );
    if (version == _versionConsejo &&
        platoElegido.value?.id == plato.id &&
        porciones.value == porcionesElegidas) {
      consejo.value = texto;
    }
  }

  // 4) Guardar en el historial.
  Future<void> guardar() async {
    final usuario = _sesion.perfil.value;
    final plato = platoElegido.value;
    if (usuario?.id == null || plato == null) return;
    await _registros.insertar(RegistroComida(
      usuarioId: usuario!.id!,
      platoId: plato.id!,
      fechaHora: DateTime.now(),
      tipoComida: tipoComida.value,
      fotoPath: rutaFoto.value,
      confianza: confianzaElegida.value,
      porciones: porciones.value,
      kcalTotal: kcalTotal,
      consejo: consejo.value,
    ));
    Get.back(result: true);
    Get.snackbar('Guardado', '${plato.nombre} agregado a tu día',
        snackPosition: SnackPosition.BOTTOM);
  }

  String _tipoPorHora(int h) {
    if (h < 11) return 'desayuno';
    if (h < 15) return 'almuerzo';
    if (h < 18) return 'merienda';
    return 'cena';
  }
}
