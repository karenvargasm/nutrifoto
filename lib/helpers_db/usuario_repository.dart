import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/modelos/usuario.dart';

class UsuarioRepository {
  Future<Usuario?> obtenerActual() async {
    final db = await DatabaseHelper.instance.database;
    final filas = await db.query('usuario', limit: 1);
    return filas.isEmpty ? null : Usuario.fromMap(filas.first);
  }

  Future<int> guardar(Usuario u) async {
    final db = await DatabaseHelper.instance.database;
    return db.insert('usuario', u.toMap());
  }
}
