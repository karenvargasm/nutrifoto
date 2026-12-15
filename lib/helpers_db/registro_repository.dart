import 'package:sqflite/sqflite.dart';

import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';

class RegistroRepository {
  RegistroRepository({Database? database}) : _database = database;

  final Database? _database;

  static const _select = '''
    SELECT r.*, p.nombre, p.es_frito
    FROM registro_comida r
    JOIN plato p ON p.id = r.plato_id
  ''';

  Future<int> insertar(RegistroComida r) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    return db.insert('registro_comida', r.toMap());
  }

  Future<List<RegistroComida>> entreFechas(
    DateTime desde,
    DateTime hasta, {
    required int usuarioId,
  }) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.rawQuery(
      '$_select WHERE r.usuario_id = ? AND r.fecha_hora >= ? AND r.fecha_hora < ? ORDER BY r.fecha_hora DESC',
      [usuarioId, desde.toIso8601String(), hasta.toIso8601String()],
    );
    return filas.map(RegistroComida.fromMap).toList();
  }

  Future<List<RegistroComida>> delDia(
    DateTime dia, {
    required int usuarioId,
  }) {
    final inicio = DateTime(dia.year, dia.month, dia.day);
    return entreFechas(
      inicio,
      inicio.add(const Duration(days: 1)),
      usuarioId: usuarioId,
    );
  }

  /// Una comida con el nombre del plato (para la pantalla de detalle).
  Future<RegistroComida?> porId(int id) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.rawQuery('$_select WHERE r.id = ? LIMIT 1', [id]);
    return filas.isEmpty ? null : RegistroComida.fromMap(filas.first);
  }

  /// Guarda los cambios de una comida ya registrada.
  Future<void> actualizar(RegistroComida r) async {
    if (r.id == null) throw ArgumentError('La comida no tiene id.');
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.update('registro_comida', r.toMap(),
        where: 'id = ?', whereArgs: [r.id]);
    if (filas != 1) throw StateError('No se encontró la comida para editarla.');
  }

  Future<void> eliminar(int id) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    await db.delete('registro_comida', where: 'id = ?', whereArgs: [id]);
  }
}
