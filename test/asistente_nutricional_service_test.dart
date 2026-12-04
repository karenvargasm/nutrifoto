import 'package:flutter_test/flutter_test.dart';
import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/modelos/usuario.dart';
import 'package:nutrifoto/utilidades/asistente_nutricional_service.dart';

void main() {
  test('el consejo considera las porciones en calorías y carbohidratos',
      () async {
    const plato = Plato(
      clave: 'saltena',
      nombre: 'Salteña',
      porcion: '1 unidad',
      kcal: 330,
      proteinasG: 12,
      carbohidratosG: 38,
      grasasG: 14,
      esFrito: false,
      altoSodio: false,
      categoria: 'masa',
    );
    const usuario = Usuario(
      nombre: 'Ana',
      edad: 30,
      sexo: 'F',
      pesoKg: 60,
      alturaCm: 160,
      condicion: 'diabetes',
      metaKcal: 2000,
    );

    final consejo = await AsistenteNutricionalService().generarConsejo(
      plato: plato,
      confianza: 0.9,
      usuario: usuario,
      kcalConsumidasHoy: 1400,
      porciones: 2,
    );

    expect(
        consejo,
        contains(
            'La cantidad elegida (2 porciones) de Salteña aporta unas 660 kcal'));
    expect(consejo, contains('pasarías tu meta de hoy por 60 kcal'));
    expect(consejo, contains('76 g'));
  });
}
