import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:nutrifoto/controladores/historial_controller.dart';

class HistorialView extends GetView<HistorialController> {
  const HistorialView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi semana')),
      body: Obx(() => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _grafico(context),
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
                      Text(controller.resumen.value),
                    ]),
              ),
              const SizedBox(height: 16),
              ...controller.registros.map((r) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.nombrePlato ?? ''),
                    subtitle: Text(
                        DateFormat("EEE d, HH:mm", 'es').format(r.fechaHora)),
                    trailing: Text('${r.kcalTotal} kcal'),
                  )),
            ],
          )),
    );
  }

  /// Barras simples por día (sin librerías externas).
  Widget _grafico(BuildContext context) {
    final dias = controller.kcalPorDia.entries.toList();
    final colores = Theme.of(context).colorScheme;
    final maximo = [controller.meta.value, ...dias.map((e) => e.value)]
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
              final pasado = e.value > controller.meta.value;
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
