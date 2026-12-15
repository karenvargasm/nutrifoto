import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/providers.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/modelos/usuario.dart';

/// Estado del formulario "Crear perfil" (los textos viven en la pantalla).
class OnboardingState {
  const OnboardingState({
    this.sexo = 'M',
    this.condicion = 'ninguna',
    this.guardando = false,
  });

  final String sexo;
  final String condicion;
  final bool guardando;

  OnboardingState copyWith({String? sexo, String? condicion, bool? guardando}) =>
      OnboardingState(
        sexo: sexo ?? this.sexo,
        condicion: condicion ?? this.condicion,
        guardando: guardando ?? this.guardando,
      );
}

class OnboardingNotifier extends Notifier<OnboardingState> {
  static const condiciones = {
    'ninguna': 'Ninguna',
    'diabetes': 'Diabetes',
    'hipertension': 'Hipertensión',
    'sobrepeso': 'Sobrepeso',
  };

  @override
  OnboardingState build() => const OnboardingState();

  void elegirSexo(String sexo) => state = state.copyWith(sexo: sexo);

  void elegirCondicion(String condicion) =>
      state = state.copyWith(condicion: condicion);

  static String? validarNumero(String? v, {double min = 1, double max = 300}) {
    final n = double.tryParse((v ?? '').replaceAll(',', '.'));
    if (n == null) return 'Ingresa un número';
    if (n < min || n > max) return 'Valor fuera de rango';
    return null;
  }

  static String? validarEdad(String? v) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null) return 'Ingresa una edad válida';
    if (n < 10 || n > 100) return 'Valor fuera de rango';
    return null;
  }

  /// Guarda el perfil y lo deja como sesión activa.
  /// Devuelve null si salió bien o el mensaje de error para mostrar.
  Future<String?> guardar({
    required String nombre,
    required String edad,
    required String peso,
    required String altura,
  }) async {
    state = state.copyWith(guardando: true);
    try {
      final edadN = int.parse(edad.trim());
      final pesoN = double.parse(peso.replaceAll(',', '.'));
      final alturaN = double.parse(altura.replaceAll(',', '.'));
      final usuario = Usuario(
        nombre: nombre.trim(),
        edad: edadN,
        sexo: state.sexo,
        pesoKg: pesoN,
        alturaCm: alturaN,
        condicion: state.condicion,
        metaKcal: Usuario.estimarMetaKcal(
            sexo: state.sexo, pesoKg: pesoN, alturaCm: alturaN, edad: edadN),
      );
      final repo = ref.read(usuarioRepositoryProvider);
      final id = await repo.guardar(usuario);
      final guardado = await repo.porId(id);
      if (guardado == null) {
        throw StateError('El perfil no apareció después de guardarlo.');
      }
      ref.read(sesionProvider.notifier).iniciar(guardado);
      return null;
    } catch (e) {
      return 'No se pudo guardar el perfil: $e';
    } finally {
      if (ref.mounted) state = state.copyWith(guardando: false);
    }
  }
}

final onboardingProvider =
    NotifierProvider.autoDispose<OnboardingNotifier, OnboardingState>(
        OnboardingNotifier.new);
