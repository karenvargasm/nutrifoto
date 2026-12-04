import 'package:sqflite/sqflite.dart';

import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/modelos/usuario.dart';

class UsuarioRepository {
  UsuarioRepository({Database? database}) : _database = database;

  final Database? _database;

  Future<List<Usuario>> todos() async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.query('usuario', orderBy: 'nombre COLLATE NOCASE');
    return filas.map(Usuario.fromMap).toList();
  }

  Future<Usuario?> porId(int id) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas =
        await db.query('usuario', where: 'id = ?', whereArgs: [id], limit: 1);
    return filas.isEmpty ? null : Usuario.fromMap(filas.first);
  }

  Future<int> guardar(Usuario usuario) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    return db.insert('usuario', usuario.toMap());
  }

  Future<void> actualizarMeta(int usuarioId, int metaKcal) async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.update(
      'usuario',
      {'meta_kcal': metaKcal},
      where: 'id = ?',
      whereArgs: [usuarioId],
    );
    if (filas != 1) {
      throw StateError('No se encontró el perfil para actualizar su meta.');
    }
  }
}
