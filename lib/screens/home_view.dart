import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:nutrifoto/fondos_pantalla/tema.dart';
import 'package:nutrifoto/reportes/anillo_calorias.dart';
import 'package:nutrifoto/controladores/home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final hoy = DateFormat("EEEE d 'de' MMMM", 'es').format(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: Text(hoy, style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
              icon: const Icon(Icons.bar_chart_rounded),
              onPressed: controller.verHistorial),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: controller.escanear,
        backgroundColor: AppColors.verdeOscuro,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.photo_camera_rounded),
        label: const Text('Foto de mi comida'),
      ),
      body: Obx(() {
        if (controller.cargando.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final nombre = controller.usuario.value?.nombre ?? '';
        return RefreshIndicator(
          onRefresh: controller.cargar,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            children: [
              Text('Hola, $nombre',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              _resumenDelDia(),
              const SizedBox(height: 24),
              Text('Comidas de hoy',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (controller.registrosHoy.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'Aún no registraste comidas. Toca el botón de la cámara.',
                      textAlign: TextAlign.center),
                ),
              ...controller.registrosHoy.map((r) => Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.verdeMenta,
                        child: Icon(
                            r.esFrito
                                ? Icons.local_fire_department
                                : Icons.restaurant,
                            color: AppColors.verdeOscuro),
                      ),
                      title: Text(r.nombrePlato ?? 'Plato'),
                      subtitle: Text(
                          '${r.tipoComida} · ${DateFormat.Hm().format(r.fechaHora)}'),
                      trailing: Text('${r.kcalTotal} kcal',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  )),
            ],
          ),
        );
      }),
    );
  }

  Widget _resumenDelDia() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: AppColors.lima, borderRadius: BorderRadius.circular(24)),
      child: Row(children: [
        AnilloCalorias(
          consumidas: controller.kcalHoy,
          restantes: controller.kcalRestantes,
          progreso: controller.progreso,
        ),
        const SizedBox(width: 20),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Meta diaria', style: TextStyle(fontSize: 12)),
            Text('${controller.meta} kcal',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('${controller.registrosHoy.length} comida(s) registrada(s)'),
          ]),
        ),
      ]),
    );
  }
}
