import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';

class RegistroRepository {
  static const _select = '''
    SELECT r.*, p.nombre, p.es_frito
    FROM registro_comida r
    JOIN plato p ON p.id = r.plato_id
  ''';

  Future<int> insertar(RegistroComida r) async {
    final db = await DatabaseHelper.instance.database;
    return db.insert('registro_comida', r.toMap());
  }

  Future<List<RegistroComida>> entreFechas(
      DateTime desde, DateTime hasta) async {
    final db = await DatabaseHelper.instance.database;
    final filas = await db.rawQuery(
      '$_select WHERE r.fecha_hora >= ? AND r.fecha_hora < ? ORDER BY r.fecha_hora DESC',
      [desde.toIso8601String(), hasta.toIso8601String()],
    );
    return filas.map(RegistroComida.fromMap).toList();
  }

  Future<List<RegistroComida>> delDia(DateTime dia) {
    final inicio = DateTime(dia.year, dia.month, dia.day);
    return entreFechas(inicio, inicio.add(const Duration(days: 1)));
  }

  Future<void> eliminar(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('registro_comida', where: 'id = ?', whereArgs: [id]);
  }
}
