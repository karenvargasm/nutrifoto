import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nutrifoto/controladores/escaneo_controller.dart';
import 'package:nutrifoto/screens/widgets_comida.dart';
import 'package:nutrifoto/utilidades/mensajes.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

class EscaneoView extends ConsumerWidget {
  const EscaneoView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(escaneoProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Analizar comida')),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        child: estado.rutaFoto == null
            ? _elegirOrigen(context, ref)
            : _resultado(context, ref, estado),
      ),
    );
  }

  Future<void> _tomar(WidgetRef ref, ImageSource origen) async {
    final error = await ref.read(escaneoProvider.notifier).tomarFoto(origen);
    if (error != null) mostrarMensaje(error);
  }

  /// Guarda y abre los resultados de esa comida, donde se pueden editar.
  Future<void> _guardar(BuildContext context, WidgetRef ref) async {
    try {
      final id = await ref.read(escaneoProvider.notifier).guardar();
      if (id == null || !context.mounted) return;
      mostrarMensaje('Comida guardada en tu día');
      Navigator.of(context)
          .pushReplacementNamed(Routes.detalle, arguments: id);
    } catch (e) {
      mostrarMensaje('No se pudo guardar la comida: $e');
    }
  }

  Widget _resultado(BuildContext context, WidgetRef ref, EscaneoState estado) {
    final acciones = ref.read(escaneoProvider.notifier);
    final plato = estado.platoElegido;
    return ListView(
      key: ValueKey(estado.rutaFoto),
      padding: const EdgeInsets.all(20),
      children: [
        if (!acciones.modeloDisponible)
          _avisoSinModelo(context, acciones.errorModelo),
        FotoComida(ruta: estado.rutaFoto),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: acciones.otraFoto,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Cambiar foto'),
          ),
        ),
        const SizedBox(height: 8),
        if (estado.analizando)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else ...[
          _opciones(estado, acciones),
          const SizedBox(height: 16),
          if (plato != null) ...[
            TarjetaNutricional(
              plato: plato,
              porciones: estado.porciones,
              pie: SelectorPorciones(
                  valor: estado.porciones,
                  alCambiar: acciones.cambiarPorciones),
            ),
            const SizedBox(height: 16),
            SelectorTipoComida(
                valor: estado.tipoComida, alCambiar: acciones.cambiarTipo),
            const SizedBox(height: 16),
            TarjetaConsejo(texto: estado.consejo),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: plato == null || estado.guardando
                ? null
                : () => _guardar(context, ref),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('Guardar en mi día'),
          ),
        ],
      ],
    );
  }

  Widget _elegirOrigen(BuildContext context, WidgetRef ref) {
    final colores = Theme.of(context).colorScheme;
    final puedeUsarCamara = ref.read(escaneoProvider.notifier).puedeUsarCamara;
    return Center(
        key: const ValueKey('elegir-origen'),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: colores.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.restaurant_rounded,
                  size: 56, color: colores.primary),
            ),
            const SizedBox(height: 20),
            Text('¿Qué hay en tu plato?',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'Toma una foto o elige una de tu galería. La analizaremos en el dispositivo.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (puedeUsarCamara) ...[
              FilledButton.icon(
                onPressed: () => _tomar(ref, ImageSource.camera),
                icon: const Icon(Icons.photo_camera_rounded),
                label: const Text('Tomar una foto'),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              onPressed: () => _tomar(ref, ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(puedeUsarCamara
                  ? 'Subir desde la galería'
                  : 'Elegir una imagen'),
            ),
          ]),
        ));
  }

  /// El modelo no cargó: se avisa y no se muestran resultados inventados.
  Widget _avisoSinModelo(BuildContext context, String? error) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.errorContainer,
            borderRadius: BorderRadius.circular(12)),
        child: Text(
            'El modelo de reconocimiento no está disponible.\n${error ?? ''}',
            style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onErrorContainer)),
      );

  /// Top 3 del clasificador; el usuario puede corregir.
  Widget _opciones(EscaneoState estado, EscaneoNotifier acciones) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            estado.predicciones.isEmpty
                ? 'No se pudo reconocer el plato.'
                : '¿Es alguno de estos?',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: estado.predicciones.map((par) {
            final (plato, conf) = par;
            return ChoiceChip(
              label: Text('${plato.nombre} ${(conf * 100).round()}%'),
              selected: estado.platoElegido?.id == plato.id,
              onSelected: (_) => acciones.elegir(plato, conf),
            );
          }).toList(),
        ),
      ]);
}
