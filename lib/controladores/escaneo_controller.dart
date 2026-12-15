import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nutrifoto/controladores/comidas_controller.dart';
import 'package:nutrifoto/controladores/providers.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';

const _sinCambio = Object();

/// Estado de la pantalla "Analizar comida".
class EscaneoState {
  const EscaneoState({
    this.rutaFoto,
    this.analizando = false,
    this.predicciones = const [],
    this.platoElegido,
    this.confianza = 0,
    this.porciones = 1,
    this.tipoComida = 'almuerzo',
    this.consejo = '',
    this.guardando = false,
  });

  final String? rutaFoto;
  final bool analizando;
  final List<(Plato, double)> predicciones; // top 3 ya cruzado con la BD
  final Plato? platoElegido;
  final double confianza;
  final double porciones;
  final String tipoComida;
  final String consejo;
  final bool guardando;

  int get kcalTotal => ((platoElegido?.kcal ?? 0) * porciones).round();

  EscaneoState copyWith({
    Object? rutaFoto = _sinCambio,
    bool? analizando,
    List<(Plato, double)>? predicciones,
    Object? platoElegido = _sinCambio,
    double? confianza,
    double? porciones,
    String? tipoComida,
    String? consejo,
    bool? guardando,
  }) =>
      EscaneoState(
        rutaFoto: identical(rutaFoto, _sinCambio)
            ? this.rutaFoto
            : rutaFoto as String?,
        analizando: analizando ?? this.analizando,
        predicciones: predicciones ?? this.predicciones,
        platoElegido: identical(platoElegido, _sinCambio)
            ? this.platoElegido
            : platoElegido as Plato?,
        confianza: confianza ?? this.confianza,
        porciones: porciones ?? this.porciones,
        tipoComida: tipoComida ?? this.tipoComida,
        consejo: consejo ?? this.consejo,
        guardando: guardando ?? this.guardando,
      );
}

/// Flujo: foto → clasificación → tabla de calorías → consejo → guardar.
class EscaneoNotifier extends Notifier<EscaneoState> {
  final _picker = ImagePicker();
  int _versionConsejo = 0;

  @override
  EscaneoState build() =>
      EscaneoState(tipoComida: tipoComidaPorHora(DateTime.now().hour));

  bool get modeloDisponible => ref.read(clasificadorProvider).disponible;
  String? get errorModelo => ref.read(clasificadorProvider).error;

  /// La cámara solo existe en Android / iOS; en Windows se elige un archivo.
  bool get puedeUsarCamara =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Abre la cámara o la galería y analiza la foto.
  /// Devuelve un mensaje de error para mostrar, o null si salió bien.
  Future<String?> tomarFoto(ImageSource origen) async {
    try {
      final foto = await _picker.pickImage(
          source: origen, maxWidth: 1024, imageQuality: 85);
      if (foto == null || !ref.mounted) return null;
      state = state.copyWith(rutaFoto: foto.path);
      return await _analizar(foto.path);
    } catch (e) {
      return 'No se pudo abrir la imagen: $e';
    }
  }

  void otraFoto() {
    _versionConsejo++;
    state = EscaneoState(tipoComida: state.tipoComida);
  }

  Future<String?> _analizar(String ruta) async {
    state = state.copyWith(
        analizando: true, consejo: '', predicciones: const [], platoElegido: null);
    try {
      // 1) IA predictiva: ¿qué plato es?
      final resultado = await ref.read(clasificadorProvider).clasificar(ruta);
      // 2) Tabla fija: datos nutricionales de cada clase
      final repo = ref.read(platoRepositoryProvider);
      final lista = <(Plato, double)>[];
      for (final p in resultado) {
        final plato = await repo.porClave(p.clave);
        if (plato != null) lista.add((plato, p.confianza));
      }
      if (!ref.mounted) return null;
      state = state.copyWith(predicciones: lista, analizando: false);
      if (lista.isNotEmpty) await elegir(lista.first.$1, lista.first.$2);
      return null;
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(
            analizando: false, predicciones: const [], platoElegido: null);
      }
      return 'No se pudo analizar la foto: $e';
    }
  }

  /// El usuario puede corregir la predicción tocando otra opción.
  Future<void> elegir(Plato plato, double confianza) async {
    state = state.copyWith(platoElegido: plato, confianza: confianza);
    await _generarConsejo();
  }

  Future<void> cambiarPorciones(double valor) async {
    state = state.copyWith(porciones: valor);
    await _generarConsejo();
  }

  void cambiarTipo(String tipo) => state = state.copyWith(tipoComida: tipo);

  // 3) Consejo local sobre el plato clasificado y las porciones elegidas.
  Future<void> _generarConsejo() async {
    final version = ++_versionConsejo;
    final usuario = ref.read(sesionProvider);
    final plato = state.platoElegido;
    if (usuario?.id == null || plato == null) return;
    final hoy = await ref
        .read(registroRepositoryProvider)
        .delDia(DateTime.now(), usuarioId: usuario!.id!);
    final texto = await ref.read(asistenteProvider).generarConsejo(
          plato: plato,
          confianza: state.confianza,
          usuario: usuario,
          kcalConsumidasHoy: hoy.fold(0, (s, r) => s + r.kcalTotal),
          porciones: state.porciones,
        );
    if (!ref.mounted || version != _versionConsejo) return;
    state = state.copyWith(consejo: texto);
  }

  // 4) Guardar en el historial. Devuelve el id de la comida nueva.
  Future<int?> guardar() async {
    final usuario = ref.read(sesionProvider);
    final plato = state.platoElegido;
    if (usuario?.id == null || plato == null) return null;
    state = state.copyWith(guardando: true);
    try {
      return await ref.read(registrosControllerProvider).guardar(RegistroComida(
            usuarioId: usuario!.id!,
            platoId: plato.id!,
            fechaHora: DateTime.now(),
            tipoComida: state.tipoComida,
            fotoPath: state.rutaFoto,
            confianza: state.confianza,
            porciones: state.porciones,
            kcalTotal: state.kcalTotal,
            consejo: state.consejo,
          ));
    } finally {
      if (ref.mounted) state = state.copyWith(guardando: false);
    }
  }
}

final escaneoProvider =
    NotifierProvider.autoDispose<EscaneoNotifier, EscaneoState>(
        EscaneoNotifier.new);
