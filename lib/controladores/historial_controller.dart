import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/comidas_controller.dart';
import 'package:nutrifoto/controladores/providers.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';

/// Datos de la pestaña "Semana".
class ResumenSemana {
  const ResumenSemana({
    required this.registros,
    required this.kcalPorDia,
    required this.meta,
    required this.resumen,
  });

  final List<RegistroComida> registros;
  final Map<DateTime, int> kcalPorDia; // últimos 7 días
  final int meta;
  final String resumen;
}

/// Últimos 7 días del perfil activo. Se recarga al guardar, editar o borrar.
final semanaProvider = FutureProvider<ResumenSemana?>((ref) async {
  ref.watch(versionRegistrosProvider);
  final usuario = ref.watch(sesionProvider);
  if (usuario?.id == null) return null;

  final hoy = DateTime.now();
  final inicio =
      DateTime(hoy.year, hoy.month, hoy.day).subtract(const Duration(days: 6));
  final fin = DateTime(hoy.year, hoy.month, hoy.day).add(const Duration(days: 1));
  final lista = await ref
      .read(registroRepositoryProvider)
      .entreFechas(inicio, fin, usuarioId: usuario!.id!);

  final mapa = <DateTime, int>{
    for (var i = 0; i < 7; i++) inicio.add(Duration(days: i)): 0
  };
  for (final r in lista) {
    final d = DateTime(r.fechaHora.year, r.fechaHora.month, r.fechaHora.day);
    mapa[d] = (mapa[d] ?? 0) + r.kcalTotal;
  }

  return ResumenSemana(
    registros: lista,
    kcalPorDia: mapa,
    meta: usuario.metaKcal,
    resumen: ref.read(asistenteProvider).resumenSemanal(lista, usuario),
  );
});
