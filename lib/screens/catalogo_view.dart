import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutrifoto/controladores/catalogo_controller.dart';
import 'package:nutrifoto/fondos_pantalla/tema.dart';
import 'package:nutrifoto/helpers_db/info_dataset.dart';
import 'package:nutrifoto/modelos/plato.dart';

/// Pestaña "Dataset": los platos (clases) que el modelo aprende y sus imágenes.
class CatalogoView extends GetView<CatalogoController> {
  const CatalogoView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dataset de platos')),
      body: Obx(() {
        if (controller.cargando.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final lista = controller.filtrados;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            _resumen(),
            const SizedBox(height: 16),
            TextField(
              onChanged: controller.buscar,
              decoration: InputDecoration(
                hintText: 'Buscar plato',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: Text('Solo fritos (${controller.totalFritos})'),
                selected: controller.soloFritos.value,
                onSelected: (_) => controller.alternarFritos(),
              ),
            ),
            const SizedBox(height: 8),
            ...lista.map(_tarjeta),
            if (lista.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Ningún plato coincide.',
                      textAlign: TextAlign.center)),
          ],
        );
      }),
    );
  }

  Widget _resumen() {
    final total = controller.totalImagenesDataset;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.lima, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('NutriFoto Dataset ${InfoDataset.version}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [
          _dato('${controller.todos.length}', 'clases'),
          _dato('$total', 'imágenes'),
          _dato('${controller.clasesConImagenes}', 'clases con fotos'),
        ]),
        const SizedBox(height: 10),
        Text(
          total == 0
              ? 'Aún no hay imágenes: ejecuta descargar_dataset.py y vuelve a correr la app.'
              : 'Meta: ${InfoDataset.metaPorClase} por clase · ${InfoDataset.division}',
          style: const TextStyle(fontSize: 12),
        ),
      ]),
    );
  }

  Widget _dato(String valor, String etiqueta) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(valor,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          Text(etiqueta, style: const TextStyle(fontSize: 11)),
        ]),
      );

  Widget _tarjeta(Plato p) {
    final fotos = controller.imagenesDe(p.clave);
    final total = controller.totalDe(p.clave);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: fotos.isEmpty ? null : () => _galeria(p, fotos),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.nombre,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('clase: ${p.clave} · ${p.porcion}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54)),
                    ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${p.kcal} kcal',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('$total fotos',
                    style: TextStyle(
                        fontSize: 12,
                        color: total == 0 ? AppColors.alerta : Colors.black54)),
              ]),
            ]),
            const SizedBox(height: 10),
            if (fotos.isNotEmpty)
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: fotos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(fotos[i],
                        width: 64, height: 64, fit: BoxFit.cover),
                  ),
                ),
              ),
            if (fotos.isNotEmpty) const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              ...InfoDataset.fuentesDe(p.clave)
                  .map((f) => _etiqueta(f, AppColors.crema)),
              if (p.esFrito) _etiqueta('Frito', const Color(0xFFFDE6CF)),
              if (p.altoSodio)
                _etiqueta('Alto en sodio', const Color(0xFFFBE0E0)),
            ]),
          ]),
        ),
      ),
    );
  }

  void _galeria(Plato p, List<String> fotos) {
    Get.dialog(Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${p.nombre} · ${fotos.length} fotos de muestra',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Flexible(
            child: GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: fotos
                  .map((f) => ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(f, fit: BoxFit.cover),
                      ))
                  .toList(),
            ),
          ),
          TextButton(onPressed: () => Get.back(), child: const Text('Cerrar')),
        ]),
      ),
    ));
  }

  Widget _etiqueta(String texto, Color fondo) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: fondo, borderRadius: BorderRadius.circular(12)),
        child: Text(texto, style: const TextStyle(fontSize: 11)),
      );
}
