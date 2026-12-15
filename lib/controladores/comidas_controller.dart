import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/providers.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';

/// Contador que sube cada vez que se guarda, edita o borra una comida.
/// Las listas (Inicio, Semana, Detalle) lo observan y se recargan solas.
class VersionRegistrosNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void cambio() => state++;
}

final versionRegistrosProvider =
    NotifierProvider<VersionRegistrosNotifier, int>(
        VersionRegistrosNotifier.new);

/// Comidas de hoy del perfil activo (pantalla Inicio).
final comidasHoyProvider =
    FutureProvider<List<RegistroComida>>((ref) async {
  ref.watch(versionRegistrosProvider);
  final perfil = ref.watch(sesionProvider);
  if (perfil?.id == null) return const [];
  return ref
      .read(registroRepositoryProvider)
      .delDia(DateTime.now(), usuarioId: perfil!.id!);
});

/// Todos los platos de la tabla nutricional (para corregir el plato al editar).
final platosProvider = FutureProvider<List<Plato>>(
    (ref) => ref.read(platoRepositoryProvider).todos());

/// Una comida guardada junto con los datos de su plato.
class DetalleComida {
  const DetalleComida(this.registro, this.plato);
  final RegistroComida registro;
  final Plato plato;
}

/// Detalle de una comida por id (pantalla de resultados / edición).
final detalleComidaProvider =
    FutureProvider.autoDispose.family<DetalleComida?, int>((ref, id) async {
  ref.watch(versionRegistrosProvider);
  final registro = await ref.read(registroRepositoryProvider).porId(id);
  if (registro == null) return null;
  final plato = await ref.read(platoRepositoryProvider).porId(registro.platoId);
  if (plato == null) return null;
  return DetalleComida(registro, plato);
});

/// Acciones sobre el historial: guardar, editar y borrar comidas.
class RegistrosController {
  RegistrosController(this.ref);
  final Ref ref;

  /// Guarda una comida nueva y devuelve su id.
  Future<int> guardar(RegistroComida registro) async {
    final id = await ref.read(registroRepositoryProvider).insertar(registro);
    _avisarCambio();
    return id;
  }

  /// Corrige una comida: plato, porciones y tipo. Recalcula kcal y consejo.
  Future<void> editar({
    required RegistroComida registro,
    required Plato plato,
    required double porciones,
    required String tipoComida,
  }) async {
    final repo = ref.read(registroRepositoryProvider);
    final cambioPlato = plato.id != registro.platoId;
    // Si el usuario corrigió el plato, ya no es una predicción: confianza 100 %.
    final confianza = cambioPlato ? 1.0 : registro.confianza;
    var consejo = registro.consejo;
    final perfil = ref.read(sesionProvider);
    if (perfil != null) {
      final delDia = await repo.delDia(registro.fechaHora,
          usuarioId: registro.usuarioId);
      final otrasKcal = delDia
          .where((r) => r.id != registro.id)
          .fold<int>(0, (suma, r) => suma + r.kcalTotal);
      consejo = await ref.read(asistenteProvider).generarConsejo(
            plato: plato,
            confianza: confianza,
            usuario: perfil,
            kcalConsumidasHoy: otrasKcal,
            porciones: porciones,
          );
    }
    await repo.actualizar(registro.copyWith(
      platoId: plato.id,
      tipoComida: tipoComida,
      confianza: confianza,
      porciones: porciones,
      kcalTotal: (plato.kcal * porciones).round(),
      consejo: consejo,
    ));
    _avisarCambio();
  }

  Future<void> eliminar(int id) async {
    await ref.read(registroRepositoryProvider).eliminar(id);
    _avisarCambio();
  }

  void _avisarCambio() => ref.read(versionRegistrosProvider.notifier).cambio();
}

final registrosControllerProvider =
    Provider<RegistrosController>((ref) => RegistrosController(ref));
