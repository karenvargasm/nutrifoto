import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/modelos/usuario.dart';

/// Asistente nutricional local basado en reglas; no decide qué plato es.
/// Usa la clasificación, la tabla fija, las porciones y el perfil para generar
/// una explicación y un consejo sin enviar datos a un servicio externo.
///
class AsistenteNutricionalService {
  static const umbralConfianza = 0.60;

  /// Prompt de referencia para una futura integración con un LLM.
  /// Se pasan datos cerrados para evitar que invente ingredientes o calorías.
  String construirPrompt({
    required Plato plato,
    required double confianza,
    required Usuario usuario,
    required int kcalConsumidasHoy,
    double porciones = 1,
  }) {
    final kcal = (plato.kcal * porciones).round();
    final proteinas = plato.proteinasG * porciones;
    final carbohidratos = plato.carbohidratosG * porciones;
    final grasas = plato.grasasG * porciones;
    return '''
Eres un asistente nutricional informativo para una app boliviana. No eres médico.
Datos confirmados (no los cambies ni agregues otros):
- Plato: ${plato.nombre} (confianza del clasificador: ${(confianza * 100).round()}%)
- Porción estándar: ${plato.porcion} | Porciones elegidas: ${_formatearPorciones(porciones)}
- Calorías: $kcal kcal | Proteínas ${proteinas.round()} g | Carbohidratos ${carbohidratos.round()} g | Grasas ${grasas.round()} g
- Frito: ${plato.esFrito ? 'sí' : 'no'} | Alto en sodio: ${plato.altoSodio ? 'sí' : 'no'}
Perfil: ${usuario.edad} años, condición: ${usuario.condicion}, meta diaria ${usuario.metaKcal} kcal, consumido hoy $kcalConsumidasHoy kcal.
Tarea: en máximo 3 oraciones simples, explica el aporte del plato y da 1 sugerencia práctica
(porción, acompañamiento o alternativa local más ligera). Si la condición no es "ninguna",
recuerda consultar a un profesional de salud.
''';
  }

  Future<String> generarConsejo({
    required Plato plato,
    required double confianza,
    required Usuario usuario,
    required int kcalConsumidasHoy,
    double porciones = 1,
  }) async {
    final partes = <String>[];
    final kcal = (plato.kcal * porciones).round();
    final carbohidratos = plato.carbohidratosG * porciones;

    if (confianza < umbralConfianza) {
      partes.add(
          'No estoy del todo seguro de que sea ${plato.nombre}; revisa si es correcto antes de guardar.');
    }

    final porcentajeMeta = (kcal / usuario.metaKcal * 100).round();
    partes.add(
        'La cantidad elegida (${_formatearPorciones(porciones)}) de ${plato.nombre} aporta unas $kcal kcal, cerca del $porcentajeMeta% de tu meta diaria.');

    final restante = usuario.metaKcal - kcalConsumidasHoy - kcal;
    if (restante < 0) {
      partes.add(
          'Con este plato pasarías tu meta de hoy por ${-restante} kcal; podrías comer media porción.');
    } else if (plato.esFrito) {
      partes.add(
          'Es un plato frito: acompáñalo con ensalada en lugar de más papa o arroz.');
    } else if (plato.categoria == 'sopa') {
      partes.add(
          'Las sopas llenan con pocas calorías; buena opción para la cena.');
    } else {
      partes.add('Te quedan unas $restante kcal para el resto del día.');
    }

    switch (usuario.condicion) {
      case 'diabetes':
        if (carbohidratos >= 60) {
          partes.add(
              'Tiene bastantes carbohidratos (${carbohidratos.round()} g); cuida la porción de arroz, papa o pan.');
        }
      case 'hipertension':
        if (plato.altoSodio) {
          partes
              .add('Suele llevar bastante sal; evita agregar más en la mesa.');
        }
      case 'sobrepeso':
        if (kcal >= 700) {
          partes.add('Es un plato pesado; compártelo o guarda la mitad.');
        }
    }
    if (usuario.condicion != 'ninguna') {
      partes.add(
          'Esta guía es informativa; consulta a tu médico o nutricionista.');
    }
    return partes.join(' ');
  }

  String _formatearPorciones(double porciones) => porciones == 1
      ? 'una porción'
      : '${porciones == porciones.roundToDouble() ? porciones.toStringAsFixed(0) : porciones.toStringAsFixed(1)} porciones';

  /// Resumen de la semana a partir del historial (plantilla local).
  String resumenSemanal(List<RegistroComida> registros, Usuario usuario) {
    if (registros.isEmpty) return 'Aún no registraste comidas esta semana.';
    final total = registros.fold<int>(0, (s, r) => s + r.kcalTotal);
    final dias = registros
        .map((r) =>
            DateTime(r.fechaHora.year, r.fechaHora.month, r.fechaHora.day))
        .toSet()
        .length;
    final promedio = (total / dias).round();
    final fritos = registros.where((r) => r.esFrito).length;
    final pctFritos = (fritos / registros.length * 100).round();

    final b = StringBuffer(
        'Promedio de $promedio kcal en $dias día(s) con registros (meta: ${usuario.metaKcal}). ');
    if (pctFritos >= 40) {
      b.write(
          'El $pctFritos% de tus comidas fueron fritas; prueba cambiar alguna por sajta, chairo o ensalada.');
    } else {
      b.write(
          'Buen equilibrio: solo el $pctFritos% de tus comidas fueron fritas.');
    }
    return b.toString();
  }
}
