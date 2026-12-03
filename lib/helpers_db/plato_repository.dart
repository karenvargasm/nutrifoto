import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/modelos/plato.dart';

class PlatoRepository {
  Future<List<Plato>> todos() async {
    final db = await DatabaseHelper.instance.database;
    final filas = await db.query('plato', orderBy: 'nombre');
    return filas.map(Plato.fromMap).toList();
  }

  /// Busca el plato por la etiqueta que devuelve el modelo.
  Future<Plato?> porClave(String clave) async {
    final db = await DatabaseHelper.instance.database;
    final filas = await db.query('plato',
        where: 'clave = ?', whereArgs: [clave], limit: 1);
    return filas.isEmpty ? null : Plato.fromMap(filas.first);
  }
}
