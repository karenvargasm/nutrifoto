import 'dart:convert';

import 'package:flutter/services.dart';

/// Lee las imágenes de muestra del dataset que vienen dentro de la app
/// (assets/dataset/nombre-clase/*.jpg) y el resumen que genera descargar_dataset.py.
class DatasetAssets {
  static Map<String, List<String>>? _imagenes;
  static Map<String, int>? _totales;

  /// clase -> rutas de las imágenes de muestra (assets).
  static Future<Map<String, List<String>>> imagenes() async {
    if (_imagenes != null) return _imagenes!;
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final mapa = <String, List<String>>{};
    for (final ruta in manifest.listAssets()) {
      final partes = ruta.split('/');
      if (partes.length != 4 ||
          partes[0] != 'assets' ||
          partes[1] != 'dataset') {
        continue;
      }
      final r = ruta.toLowerCase();
      if (!(r.endsWith('.jpg') ||
          r.endsWith('.jpeg') ||
          r.endsWith('.png') ||
          r.endsWith('.webp'))) {
        continue;
      }
      mapa.putIfAbsent(partes[2], () => []).add(ruta);
    }
    for (final lista in mapa.values) {
      lista.sort();
    }
    return _imagenes = mapa;
  }

  /// clase -> cantidad total de imágenes en la carpeta dataset/ (según resumen.json).
  static Future<Map<String, int>> totales() async {
    if (_totales != null) return _totales!;
    try {
      final texto = await rootBundle.loadString('assets/dataset/resumen.json');
      final json = jsonDecode(texto) as Map<String, dynamic>;
      final clases = (json['clases'] as Map<String, dynamic>? ?? {});
      _totales = clases.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      _totales = {};
    }
    return _totales!;
  }

  /// Si la ruta es una imagen del dataset, devuelve su clase (el nombre de la carpeta).
  static String? claseDeRuta(String ruta) {
    final partes = ruta.split('/');
    if (partes.length == 4 && partes[0] == 'assets' && partes[1] == 'dataset') {
      return partes[2];
    }
    return null;
  }
}
