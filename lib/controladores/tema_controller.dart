import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutrifoto/helpers_db/preferencias_repository.dart';

class TemaController extends GetxController {
  TemaController(this._preferencias, ThemeMode temaInicial)
      : modo = temaInicial.obs;

  final PreferenciasRepository _preferencias;
  final Rx<ThemeMode> modo;

  Future<void> alternar() async {
    final nuevoModo =
        modo.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await _preferencias.guardarTema(nuevoModo);
    modo.value = nuevoModo;
  }
}
