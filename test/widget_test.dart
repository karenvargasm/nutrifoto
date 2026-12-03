import 'package:flutter_test/flutter_test.dart';
import 'package:nutrifoto/modelos/usuario.dart';

void main() {
  test('La meta diaria de kcal se estima con Mifflin-St Jeor', () {
    final meta =
        Usuario.estimarMetaKcal(sexo: 'F', pesoKg: 58, alturaCm: 162, edad: 21);
    expect(meta, 1824);
  });
}
