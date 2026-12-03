import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'package:nutrifoto/utilidades/dataset_assets.dart';

/// Resultado de la IA predictiva: etiqueta del plato + confianza (0..1).
class Prediccion {
  final String clave;
  final double confianza;
  const Prediccion(this.clave, this.confianza);
}

/// Las 15 clases (platos) del proyecto. El modelo entrenado puede reconocer
/// solo una parte: las suyas, en orden, están en assets/model/labels.txt.
const etiquetasModelo = [
  'saltena',
  'tucumana',
  'silpancho',
  'pique_macho',
  'sopa_mani',
  'chairo',
  'fricase',
  'majadito',
  'sajta',
  'anticucho',
  'charquekan',
  'papa_rellena',
  'api_pastel',
  'pollo_broaster',
  'ensalada',
];

/// Contrato de la IA predictiva. El resto de la app solo conoce esta interfaz.
abstract class ClasificadorService {
  /// true si el modelo real está cargado y puede reconocer fotos.
  bool get disponible;

  /// Clases que el modelo puede devolver (orden de labels.txt).
  List<String> get clases;

  /// Por qué no se pudo cargar el modelo (null si está disponible).
  String? get error;

  /// Devuelve las 3 clases más probables, ordenadas de mayor a menor.
  Future<List<Prediccion>> clasificar(String rutaImagen);

  /// Carga el modelo real. No hay modo simulado: si falla, la app lo avisa
  /// en vez de inventar resultados.
  static Future<ClasificadorService> crear() async {
    try {
      return await ClasificadorTFLite.cargar();
    } catch (e) {
      // En Windows, tflite_flutter necesita una DLL que no viene incluida.
      return ClasificadorNoDisponible(Platform.isWindows
          ? 'Falta la librería de TensorFlow Lite para Windows '
              '(blobs/libtensorflowlite_c-win.dll, ver README). Detalle: $e'
          : 'No se pudo cargar el modelo: $e');
    }
  }
}

/// Clasificador real: MobileNetV2 entrenado con ml/entrenar_modelo.py.
/// Entrada float32 [1, 224, 224, 3] con píxeles RGB 0-255 (el modelo
/// normaliza adentro). Salida: probabilidades en el orden de labels.txt.
class ClasificadorTFLite implements ClasificadorService {
  static const _modelo = 'assets/model/nutrifoto_mobilenet.tflite';
  static const _etiquetas = 'assets/model/labels.txt';
  static const tam = 224;

  final Interpreter _interprete;
  @override
  final List<String> clases;

  ClasificadorTFLite._(this._interprete, this.clases);

  static Future<ClasificadorTFLite> cargar() async {
    final texto = await rootBundle.loadString(_etiquetas);
    final clases = texto
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final interprete = await Interpreter.fromAsset(_modelo);
    final salida = interprete.getOutputTensor(0).shape;
    if (salida.last != clases.length) {
      interprete.close();
      throw StateError(
          'labels.txt tiene ${clases.length} clases y el modelo ${salida.last}');
    }
    return ClasificadorTFLite._(interprete, clases);
  }

  @override
  bool get disponible => true;

  @override
  String? get error => null;

  @override
  Future<List<Prediccion>> clasificar(String rutaImagen) async {
    // Las fotos de muestra del dataset vienen dentro de la app (assets);
    // las de cámara / galería son archivos.
    final bytes = DatasetAssets.claseDeRuta(rutaImagen) != null
        ? (await rootBundle.load(rutaImagen)).buffer.asUint8List()
        : await File(rutaImagen).readAsBytes();

    // Decodificar y redimensionar es lo más lento: se hace en otro isolate
    // para no congelar la pantalla.
    final pixeles = await Isolate.run(() => _preparar(bytes));

    final entrada = pixeles.reshape([1, tam, tam, 3]);
    final salida = List.filled(clases.length, 0.0).reshape([1, clases.length]);
    _interprete.run(entrada, salida);

    final probs = (salida[0] as List).cast<double>();
    final orden = List.generate(probs.length, (i) => i)
      ..sort((a, b) => probs[b].compareTo(probs[a]));
    return [for (final i in orden.take(3)) Prediccion(clases[i], probs[i])];
  }

  /// Igual que en el entrenamiento: RGB, 224x224 estirado, valores 0-255.
  static Float32List _preparar(Uint8List bytes) {
    final original = img.decodeImage(bytes);
    if (original == null) throw const FormatException('Imagen no válida');
    final foto = img.copyResize(img.bakeOrientation(original),
        width: tam, height: tam, interpolation: img.Interpolation.linear);
    final datos = Float32List(tam * tam * 3);
    var i = 0;
    for (var y = 0; y < tam; y++) {
      for (var x = 0; x < tam; x++) {
        final p = foto.getPixel(x, y);
        datos[i++] = p.r.toDouble();
        datos[i++] = p.g.toDouble();
        datos[i++] = p.b.toDouble();
      }
    }
    return datos;
  }
}

/// Se usa cuando el modelo no se pudo cargar: NO inventa resultados,
/// solo informa el error.
class ClasificadorNoDisponible implements ClasificadorService {
  ClasificadorNoDisponible(this.error);

  @override
  final String error;

  @override
  bool get disponible => false;

  @override
  List<String> get clases => const [];

  @override
  Future<List<Prediccion>> clasificar(String rutaImagen) async =>
      throw StateError('El modelo de reconocimiento no está disponible. $error');
}
