import 'package:flutter/material.dart';

import 'package:nutrifoto/fondos_pantalla/tema.dart';

/// Anillo con las kcal consumidas y las restantes del día.
class AnilloCalorias extends StatelessWidget {
  const AnilloCalorias(
      {super.key,
      required this.consumidas,
      required this.restantes,
      required this.progreso});

  final int consumidas;
  final int restantes;
  final double progreso;

  @override
  Widget build(BuildContext context) {
    final excedido = restantes < 0;
    final colores = Theme.of(context).colorScheme;
    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: progreso,
            strokeWidth: 12,
            strokeCap: StrokeCap.round,
            backgroundColor: colores.surfaceContainerHighest,
            color: excedido ? AppColors.alerta : colores.primary,
          ),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$consumidas',
              style:
                  const TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
          Text(
              excedido ? '${-restantes} kcal de más' : '$restantes kcal libres',
              style: const TextStyle(fontSize: 12)),
        ]),
      ]),
    );
  }
}
