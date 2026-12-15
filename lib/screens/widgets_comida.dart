import 'dart:io';

import 'package:flutter/material.dart';

import 'package:nutrifoto/fondos_pantalla/tema.dart';
import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';

/// Piezas visuales compartidas por "Analizar comida" y "Detalle de comida".

/// Foto de la comida; si el archivo ya no existe muestra un ícono.
class FotoComida extends StatelessWidget {
  const FotoComida({super.key, required this.ruta, this.alto = 300});
  final String? ruta;
  final double alto;

  bool get _existe => ruta != null && File(ruta!).existsSync();

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    if (!_existe) {
      return Container(
        height: alto * 0.6,
        decoration: BoxDecoration(
          color: colores.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Icon(Icons.restaurant_rounded,
            size: 56, color: colores.onSurfaceVariant),
      );
    }
    return Column(children: [
      GestureDetector(
        onTap: () => verFotoCompleta(context, ruta!),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: alto,
            width: double.infinity,
            color: Colors.black,
            child: Image.file(File(ruta!), fit: BoxFit.contain),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('Toca la foto para verla en grande',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
      ),
    ]);
  }
}

/// Foto a pantalla completa, con zoom (pellizcar o rueda del mouse).
void verFotoCompleta(BuildContext context, String ruta) {
  showDialog<void>(
    context: context,
    builder: (contexto) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 5,
            child: Center(child: Image.file(File(ruta), fit: BoxFit.contain)),
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: IconButton.filled(
            onPressed: () => Navigator.of(contexto).pop(),
            icon: const Icon(Icons.close),
          ),
        ),
      ]),
    ),
  );
}

/// Nombre, kcal totales y macros escalados por las porciones.
class TarjetaNutricional extends StatelessWidget {
  const TarjetaNutricional({
    super.key,
    required this.plato,
    required this.porciones,
    this.pie,
  });

  final Plato plato;
  final double porciones;
  final Widget? pie; // por ejemplo el slider de porciones

  @override
  Widget build(BuildContext context) {
    final kcal = (plato.kcal * porciones).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(plato.nombre,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700))),
            Text('$kcal',
                style:
                    const TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
            const Text(' kcal'),
          ]),
          Text('Porción estándar: ${plato.porcion}',
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 4, children: [
            _macro('Proteínas', plato.proteinasG, AppColors.proteina),
            _macro('Carbos', plato.carbohidratosG, AppColors.carbo),
            _macro('Grasas', plato.grasasG, AppColors.grasa),
          ]),
          if (pie != null) ...[const SizedBox(height: 12), pie!],
        ]),
      ),
    );
  }

  Widget _macro(String nombre, double g, Color color) => Chip(
        avatar: CircleAvatar(backgroundColor: color, radius: 6),
        label: Text('$nombre ${(g * porciones).round()} g'),
      );
}

/// Slider de porciones (0.5 – 2).
class SelectorPorciones extends StatelessWidget {
  const SelectorPorciones(
      {super.key, required this.valor, required this.alCambiar});
  final double valor;
  final ValueChanged<double> alCambiar;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Text('Porciones'),
      Expanded(
        child: Slider(
          value: valor,
          min: 0.5,
          max: 2,
          divisions: 3,
          label: '$valor',
          onChanged: alCambiar,
        ),
      ),
      Text('x$valor'),
    ]);
  }
}

/// Chips para elegir desayuno / almuerzo / merienda / cena.
class SelectorTipoComida extends StatelessWidget {
  const SelectorTipoComida(
      {super.key, required this.valor, required this.alCambiar});
  final String valor;
  final ValueChanged<String> alCambiar;

  static String etiqueta(String tipo) =>
      tipo.isEmpty ? tipo : tipo[0].toUpperCase() + tipo.substring(1);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Tipo de comida',
          style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: tiposComida
            .map((t) => ChoiceChip(
                  label: Text(etiqueta(t)),
                  selected: valor == t,
                  onSelected: (_) => alCambiar(t),
                ))
            .toList(),
      ),
    ]);
  }
}

/// Recuadro con el consejo del asistente.
class TarjetaConsejo extends StatelessWidget {
  const TarjetaConsejo({super.key, required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colores.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.auto_awesome, color: colores.primary, size: 18),
          const SizedBox(width: 6),
          const Text('Consejo nutricional',
              style: TextStyle(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        Text(texto.isEmpty ? 'Generando...' : texto),
      ]),
    );
  }
}
