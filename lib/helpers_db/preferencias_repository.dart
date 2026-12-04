import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import 'package:nutrifoto/helpers_db/database_helper.dart';

class PreferenciasRepository {
  PreferenciasRepository({Database? database}) : _database = database;

  static const _claveTema = 'tema';
  final Database? _database;

  Future<ThemeMode> obtenerTema() async {
    final db = _database ?? await DatabaseHelper.instance.database;
    final filas = await db.query(
      'preferencias_app',
      columns: ['valor'],
      where: 'clave = ?',
      whereArgs: [_claveTema],
      limit: 1,
    );
    if (filas.isEmpty) return ThemeMode.light;

    switch (filas.first['valor']) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        throw FormatException('La preferencia de tema guardada no es válida.');
    }
  }

  Future<void> guardarTema(ThemeMode tema) async {
    if (tema != ThemeMode.light && tema != ThemeMode.dark) {
      throw ArgumentError.value(tema, 'tema', 'Debe ser claro u oscuro.');
    }
    final db = _database ?? await DatabaseHelper.instance.database;
    await db.insert(
      'preferencias_app',
      {'clave': _claveTema, 'valor': tema == ThemeMode.dark ? 'dark' : 'light'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
