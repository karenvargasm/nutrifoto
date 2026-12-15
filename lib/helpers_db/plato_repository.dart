import 'package:sqflite/sqflite.dart';

import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/modelos/plato.dart';

class PlatoRepository {
  PlatoRepository({Database? database}) : _database = database;

  final Database? _database;

  Future<List<Plato>> todos() async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.query('plato', orderBy: 'nombre');
    return filas.map(Plato.fromMap).toList();
  }

  Future<Plato?> porId(int id) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas =
        await db.query('plato', where: 'id = ?', whereArgs: [id], limit: 1);
    return filas.isEmpty ? null : Plato.fromMap(filas.first);
  }

  /// Busca el plato por la etiqueta que devuelve el modelo.
  Future<Plato?> porClave(String clave) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.query('plato',
        where: 'clave = ?', whereArgs: [clave], limit: 1);
    return filas.isEmpty ? null : Plato.fromMap(filas.first);
  }
}
