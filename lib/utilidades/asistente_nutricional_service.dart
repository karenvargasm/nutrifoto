import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/modelos/usuario.dart';

/// IA generativa (apoyo). Regla clave del diseño: NUNCA decide qué plato es.
/// Solo recibe lo que ya clasificó la IA predictiva + datos de la tabla fija
/// + el perfil, y lo convierte en una explicación y un consejo.
///
/// AVANCE v0.1: genera el texto con plantillas locales (sin internet).
/// Siguiente entrega: enviar [construirPrompt] a un modelo de lenguaje por API
/// y usar estas plantillas como respaldo cuando no haya conexión.
class AsistenteNutricionalService {
  static const umbralConfianza = 0.60;

  /// Prompt que se enviará al LLM. Se pasan datos cerrados para evitar
  /// que el modelo "invente" ingredientes o calorías.
  String construirPrompt({
    required Plato plato,
    required double confianza,
    required Usuario usuario,
    required int kcalConsumidasHoy,
  }) {
    return '''
Eres un asistente nutricional informativo para una app boliviana. No eres médico.
Datos confirmados (no los cambies ni agregues otros):
- Plato: ${plato.nombre} (confianza del clasificador: ${(confianza * 100).round()}%)
- Porción estándar: ${plato.porcion}
- Calorías: ${plato.kcal} kcal | Proteínas ${plato.proteinasG} g | Carbohidratos ${plato.carbohidratosG} g | Grasas ${plato.grasasG} g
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
  }) async {
    final partes = <String>[];

    if (confianza < umbralConfianza) {
      partes.add(
          'No estoy del todo seguro de que sea ${plato.nombre}; revisa si es correcto antes de guardar.');
    }

    final porcentajeMeta = (plato.kcal / usuario.metaKcal * 100).round();
    partes.add(
        '${plato.nombre} aporta unas ${plato.kcal} kcal, cerca del $porcentajeMeta% de tu meta diaria.');

    final restante = usuario.metaKcal - kcalConsumidasHoy - plato.kcal;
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
        if (plato.carbohidratosG >= 60) {
          partes.add(
              'Tiene bastantes carbohidratos (${plato.carbohidratosG.round()} g); cuida la porción de arroz, papa o pan.');
        }
      case 'hipertension':
        if (plato.altoSodio) {
          partes
              .add('Suele llevar bastante sal; evita agregar más en la mesa.');
        }
      case 'sobrepeso':
        if (plato.kcal >= 700) {
          partes.add('Es un plato pesado; compártelo o guarda la mitad.');
        }
    }
    if (usuario.condicion != 'ninguna') {
      partes.add(
          'Esta guía es informativa; consulta a tu médico o nutricionista.');
    }
    return partes.join(' ');
  }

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
