import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nutrifoto/helpers_db/preferencias_repository.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';

void main() {
  late Database database;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE usuario(
              id INTEGER PRIMARY KEY,
              nombre TEXT NOT NULL,
              edad INTEGER NOT NULL DEFAULT 30,
              sexo TEXT NOT NULL DEFAULT 'F',
              peso_kg REAL NOT NULL DEFAULT 60,
              altura_cm REAL NOT NULL DEFAULT 160,
              condicion TEXT NOT NULL DEFAULT 'ninguna',
              meta_kcal INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE plato(
              id INTEGER PRIMARY KEY,
              nombre TEXT NOT NULL,
              es_frito INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE registro_comida(
              id INTEGER PRIMARY KEY,
              usuario_id INTEGER NOT NULL,
              plato_id INTEGER NOT NULL,
              fecha_hora TEXT NOT NULL,
              tipo_comida TEXT NOT NULL,
              foto_path TEXT,
              confianza REAL NOT NULL,
              porciones REAL NOT NULL,
              kcal_total INTEGER NOT NULL,
              consejo TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE preferencias_app(
              clave TEXT PRIMARY KEY,
              valor TEXT NOT NULL
            )
          ''');
          await db.insert('plato', {'id': 1, 'nombre': 'Salteña'});
          await db.insert('usuario', {
            'id': 1,
            'nombre': 'Ana',
            'meta_kcal': 1800,
          });
          await db.insert('usuario', {
            'id': 2,
            'nombre': 'Luis',
            'meta_kcal': 2200,
          });
          for (final (id, usuarioId) in [(1, 1), (2, 2)]) {
            await db.insert('registro_comida', {
              'id': id,
              'usuario_id': usuarioId,
              'plato_id': 1,
              'fecha_hora': DateTime(2026, 12, 3, 12).toIso8601String(),
              'tipo_comida': 'almuerzo',
              'confianza': 0.9,
              'porciones': 1,
              'kcal_total': 330,
            });
          }
        },
      ),
    );
  });

  tearDown(() => database.close());

  test('el historial diario solo devuelve comidas del perfil activo', () async {
    final registros = await RegistroRepository(database: database).delDia(
      DateTime(2026, 12, 3),
      usuarioId: 1,
    );

    expect(registros, hasLength(1));
    expect(registros.single.usuarioId, 1);
    expect(registros.single.nombrePlato, 'Salteña');
  });

  test('cambiar la meta de un perfil no modifica los otros', () async {
    final usuarios = UsuarioRepository(database: database);

    await usuarios.actualizarMeta(1, 2000);

    final filas = await database.query('usuario', orderBy: 'id');
    expect(filas.map((fila) => fila['meta_kcal']).toList(), [2000, 2200]);
  });

  test('el modo oscuro se conserva como preferencia local', () async {
    final preferencias = PreferenciasRepository(database: database);

    expect(await preferencias.obtenerTema(), ThemeMode.light);
    await preferencias.guardarTema(ThemeMode.dark);
    expect(await preferencias.obtenerTema(), ThemeMode.dark);
  });
}
