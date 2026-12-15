import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:nutrifoto/controladores/historial_controller.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

class HistorialView extends ConsumerWidget {
  const HistorialView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi semana')),
      body: ref.watch(semanaProvider).when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No se pudo cargar la semana: $e',
                    textAlign: TextAlign.center),
              ),
            ),
            data: (semana) {
              if (semana == null) return const SizedBox.shrink();
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _grafico(context, semana),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Resumen de la semana',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text(semana.resumen),
                        ]),
                  ),
                  const SizedBox(height: 16),
                  ...semana.registros.map((r) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: r.id == null
                            ? null
                            : () => Navigator.of(context)
                                .pushNamed(Routes.detalle, arguments: r.id),
                        title: Text(r.nombrePlato ?? ''),
                        subtitle: Text(
                            '${DateFormat("EEE d, HH:mm", 'es').format(r.fechaHora)} · ${r.tipoComida}'),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('${r.kcalTotal} kcal'),
                          const Icon(Icons.chevron_right_rounded),
                        ]),
                      )),
                ],
              );
            },
          ),
    );
  }

  /// Barras simples por día (sin librerías externas).
  Widget _grafico(BuildContext context, ResumenSemana semana) {
    final dias = semana.kcalPorDia.entries.toList();
    final colores = Theme.of(context).colorScheme;
    final maximo = [semana.meta, ...dias.map((e) => e.value)]
        .reduce((a, b) => a > b ? a : b);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 160,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: dias.map((e) {
              final alto = maximo == 0 ? 0.0 : e.value / maximo * 120;
              final pasado = e.value > semana.meta;
              return Expanded(
                child:
                    Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(
                    height: alto,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: pasado ? colores.error : colores.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(DateFormat.E('es').format(e.key),
                      style: const TextStyle(fontSize: 11)),
                ]),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
