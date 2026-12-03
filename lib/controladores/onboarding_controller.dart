import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutrifoto/utilidades/rutas.dart';
import 'package:nutrifoto/modelos/usuario.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';

class OnboardingController extends GetxController {
  final _repo = Get.find<UsuarioRepository>();

  final formKey = GlobalKey<FormState>();
  final nombreCtrl = TextEditingController();
  final edadCtrl = TextEditingController();
  final pesoCtrl = TextEditingController();
  final alturaCtrl = TextEditingController();

  final sexo = 'M'.obs;
  final condicion = 'ninguna'.obs;
  final guardando = false.obs;

  static const condiciones = {
    'ninguna': 'Ninguna',
    'diabetes': 'Diabetes',
    'hipertension': 'Hipertensión',
    'sobrepeso': 'Sobrepeso',
  };

  String? validarNumero(String? v, {double min = 1, double max = 300}) {
    final n = double.tryParse((v ?? '').replaceAll(',', '.'));
    if (n == null) return 'Ingresa un número';
    if (n < min || n > max) return 'Valor fuera de rango';
    return null;
  }

  String? validarEdad(String? v) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null) return 'Ingresa una edad válida';
    if (n < 10 || n > 100) return 'Valor fuera de rango';
    return null;
  }

  Future<void> guardar() async {
    if (!formKey.currentState!.validate()) return;
    guardando.value = true;

    final edad = int.parse(edadCtrl.text);
    final peso = double.parse(pesoCtrl.text.replaceAll(',', '.'));
    final altura = double.parse(alturaCtrl.text.replaceAll(',', '.'));

    await _repo.guardar(Usuario(
      nombre: nombreCtrl.text.trim(),
      edad: edad,
      sexo: sexo.value,
      pesoKg: peso,
      alturaCm: altura,
      condicion: condicion.value,
      metaKcal: Usuario.estimarMetaKcal(
          sexo: sexo.value, pesoKg: peso, alturaCm: altura, edad: edad),
    ));

    guardando.value = false;
    Get.offAllNamed(Routes.menu);
  }

  @override
  void onClose() {
    nombreCtrl.dispose();
    edadCtrl.dispose();
    pesoCtrl.dispose();
    alturaCtrl.dispose();
    super.onClose();
  }
}
