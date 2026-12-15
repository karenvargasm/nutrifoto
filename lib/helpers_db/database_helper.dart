import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:nutrifoto/helpers_db/seed_platos.dart';

/// Base de datos local (SQLite) para perfiles, platos, comidas y preferencias.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _nombreBd = 'nutrifoto.db';
  static const _version = 2;
  Database? _db;

  /// Crea las tablas y los platos iniciales en otra base (la usan las pruebas).
  static Future<void> crearEsquema(Database db) =>
      instance._crearTablas(db, _version);

  Future<Database> get database async {
    _db ??= await _abrir();
    return _db!;
  }

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), _nombreBd);
    return openDatabase(
      ruta,
      version: _version,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _crearTablas,
      onUpgrade: _migrar,
      onOpen: _garantizarPlatosIniciales,
    );
  }

  Future<void> _migrar(
      Database db, int versionAnterior, int versionNueva) async {
    if (versionAnterior < 2) {
      await db.execute('''
        CREATE TABLE preferencias_app(
          clave TEXT PRIMARY KEY,
          valor TEXT NOT NULL
        )
      ''');
    }
  }

  Future<void> _garantizarPlatosIniciales(Database db) async {
    final batch = db.batch();
    for (final p in platosIniciales) {
      batch.insert(
        'plato',
        p.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> _crearTablas(Database db, int version) async {
    await db.execute('''
      CREATE TABLE usuario(
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre      TEXT    NOT NULL,
        edad        INTEGER NOT NULL,
        sexo        TEXT    NOT NULL CHECK (sexo IN ('M','F')),
        peso_kg     REAL    NOT NULL,
        altura_cm   REAL    NOT NULL,
        condicion   TEXT    NOT NULL DEFAULT 'ninguna',
        meta_kcal   INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE plato(
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        clave            TEXT    NOT NULL UNIQUE,
        nombre           TEXT    NOT NULL,
        porcion          TEXT    NOT NULL,
        kcal             INTEGER NOT NULL,
        proteinas_g      REAL    NOT NULL,
        carbohidratos_g  REAL    NOT NULL,
        grasas_g         REAL    NOT NULL,
        es_frito         INTEGER NOT NULL DEFAULT 0,
        alto_sodio       INTEGER NOT NULL DEFAULT 0,
        categoria        TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE registro_comida(
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        usuario_id   INTEGER NOT NULL REFERENCES usuario(id) ON DELETE CASCADE,
        plato_id     INTEGER NOT NULL REFERENCES plato(id),
        fecha_hora   TEXT    NOT NULL,
        tipo_comida  TEXT    NOT NULL,
        foto_path    TEXT,
        confianza    REAL    NOT NULL,
        porciones    REAL    NOT NULL DEFAULT 1,
        kcal_total   INTEGER NOT NULL,
        consejo      TEXT
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_registro_fecha ON registro_comida(fecha_hora)');

    await db.execute('''
      CREATE TABLE resumen_semanal(
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        usuario_id     INTEGER NOT NULL REFERENCES usuario(id) ON DELETE CASCADE,
        semana_inicio  TEXT    NOT NULL,
        kcal_total     INTEGER NOT NULL,
        texto          TEXT    NOT NULL,
        UNIQUE(usuario_id, semana_inicio)
      )
    ''');

    await db.execute('''
      CREATE TABLE preferencias_app(
        clave TEXT PRIMARY KEY,
        valor TEXT NOT NULL
      )
    ''');

    // Datos iniciales: los platos que el modelo sabe reconocer.
    final batch = db.batch();
    for (final p in platosIniciales) {
      batch.insert('plato', p.toMap());
    }
    await batch.commit(noResult: true);
  }
}
