import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nutrifoto/fondos_pantalla/tema.dart';
import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/controladores/escaneo_controller.dart';

class EscaneoView extends GetView<EscaneoController> {
  const EscaneoView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analizar comida')),
      body: Obx(() {
        if (controller.rutaFoto.value == null) return _elegirOrigen();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            controller.modeloDisponible ? _avisoModelo() : _avisoSinModelo(),
            // La foto se ve COMPLETA (contain), sin recortes; tocándola se amplía.
            GestureDetector(
              onTap: () => _verFotoCompleta(controller.rutaFoto.value!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  height: 300,
                  width: double.infinity,
                  color: Colors.black,
                  child: _imagen(controller.rutaFoto.value!, BoxFit.contain),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Toca la foto para verla en grande',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.black54)),
            ),
            TextButton.icon(
              onPressed: controller.otraFoto,
              icon: const Icon(Icons.refresh),
              label: const Text('Probar con otra foto'),
            ),
            const SizedBox(height: 16),
            if (controller.analizando.value)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator()))
            else ...[
              _opciones(),
              const SizedBox(height: 16),
              if (controller.platoElegido.value != null)
                _detalle(controller.platoElegido.value!),
              const SizedBox(height: 16),
              _consejo(),
              const SizedBox(height: 24),
              FilledButton(
                  onPressed: controller.guardar,
                  child: const Text('Guardar en mi día')),
            ],
          ],
        );
      }),
    );
  }

  /// Muestra la foto según de dónde venga: dataset (asset), web o archivo.
  Widget _imagen(String ruta, BoxFit ajuste) {
    if (controller.fotoEsDelDataset) return Image.asset(ruta, fit: ajuste);
    if (kIsWeb) return Image.network(ruta, fit: ajuste);
    return Image.file(File(ruta), fit: ajuste);
  }

  /// Foto a pantalla completa, con zoom (pellizcar o rueda del mouse).
  void _verFotoCompleta(String ruta) {
    Get.dialog(
      Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(child: _imagen(ruta, BoxFit.contain)),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: IconButton.filled(
              onPressed: Get.back,
              icon: const Icon(Icons.close),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _elegirOrigen() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.restaurant_menu_rounded,
                size: 72, color: AppColors.verdeOscuro),
            const SizedBox(height: 16),
            const Text(
                'Toma una foto de tu plato desde arriba y con buena luz.',
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            if (controller.puedeUsarCamara) ...[
              FilledButton.icon(
                onPressed: () => controller.tomarFoto(ImageSource.camera),
                icon: const Icon(Icons.photo_camera),
                label: const Text('Abrir cámara'),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              onPressed: () => controller.tomarFoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(controller.puedeUsarCamara
                  ? 'Elegir de la galería'
                  : 'Elegir una imagen'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _elegirDelDataset,
              icon: const Icon(Icons.collections_outlined),
              label: const Text('Probar con una foto del dataset'),
            ),
          ]),
        ),
      );

  Future<void> _elegirDelDataset() async {
    final fotos = await controller.fotosDelDataset();
    if (fotos.isEmpty) {
      Get.snackbar('Sin imágenes',
          'Ejecuta descargar_dataset.py para agregar fotos al dataset.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    Get.bottomSheet(
      Container(
        height: 460,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          const Text('Elige una foto del dataset',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4, mainAxisSpacing: 6, crossAxisSpacing: 6),
              itemCount: fotos.length,
              itemBuilder: (_, i) => InkWell(
                onTap: () {
                  Get.back();
                  controller.usarFotoDelDataset(fotos[i]);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(fotos[i], fit: BoxFit.cover),
                ),
              ),
            ),
          ),
        ]),
      ),
      isScrollControlled: true,
    );
  }

  /// El modelo no cargó: se avisa y no se muestran resultados inventados.
  Widget _avisoSinModelo() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(12)),
        child: Text(
            'El modelo de reconocimiento no está disponible.\n${controller.errorModelo ?? ''}',
            style: const TextStyle(fontSize: 12)),
      );

  /// El modelo real solo conoce los platos con los que fue entrenado.
  Widget _avisoModelo() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: AppColors.verdeMenta,
            borderRadius: BorderRadius.circular(12)),
        child: Text(
            'Modelo MobileNetV2 en el dispositivo · reconoce ${controller.clasesModelo.length} platos: '
            '${controller.clasesModelo.join(', ')}.',
            style: const TextStyle(fontSize: 12)),
      );

  /// Top 3 del clasificador; el usuario puede corregir.
  Widget _opciones() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('¿Es alguno de estos?',
            style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: controller.predicciones.map((par) {
            final (plato, conf) = par;
            return ChoiceChip(
              label: Text('${plato.nombre} ${(conf * 100).round()}%'),
              selected: controller.platoElegido.value?.id == plato.id,
              onSelected: (_) => controller.elegir(plato, conf),
            );
          }).toList(),
        ),
      ]);

  Widget _detalle(Plato p) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(p.nombre,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700))),
              Text('${controller.kcalTotal}',
                  style: const TextStyle(
                      fontSize: 30, fontWeight: FontWeight.w700)),
              const Text(' kcal'),
            ]),
            Text('Porción estándar: ${p.porcion}',
                style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              _macro('Proteínas', p.proteinasG, AppColors.proteina),
              _macro('Carbos', p.carbohidratosG, AppColors.carbo),
              _macro('Grasas', p.grasasG, AppColors.grasa),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              const Text('Porciones'),
              Expanded(
                child: Slider(
                  value: controller.porciones.value,
                  min: 0.5,
                  max: 2,
                  divisions: 3,
                  label: '${controller.porciones.value}',
                  onChanged: controller.cambiarPorciones,
                ),
              ),
              Text('x${controller.porciones.value}'),
            ]),
          ]),
        ),
      );

  Widget _macro(String nombre, double g, Color color) => Chip(
        avatar: CircleAvatar(backgroundColor: color, radius: 6),
        label: Text('$nombre ${(g * controller.porciones.value).round()} g'),
      );

  Widget _consejo() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient:
              const LinearGradient(colors: [AppColors.lima, Colors.white]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.auto_awesome, color: AppColors.verdeOscuro, size: 18),
            SizedBox(width: 6),
            Text('Consejo IA', style: TextStyle(fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          Text(controller.consejo.value.isEmpty
              ? 'Generando...'
              : controller.consejo.value),
        ]),
      );
}
