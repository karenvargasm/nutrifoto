-- NutriFoto: esquema de la base de datos local (SQLite)
-- Se crea automáticamente en helpers_db/database_helper.dart

CREATE TABLE usuario(
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre      TEXT    NOT NULL,
        edad        INTEGER NOT NULL,
        sexo        TEXT    NOT NULL CHECK (sexo IN ('M','F')),
        peso_kg     REAL    NOT NULL,
        altura_cm   REAL    NOT NULL,
        condicion   TEXT    NOT NULL DEFAULT 'ninguna',
        meta_kcal   INTEGER NOT NULL
      );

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
      );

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
      );

CREATE TABLE resumen_semanal(
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        usuario_id     INTEGER NOT NULL REFERENCES usuario(id) ON DELETE CASCADE,
        semana_inicio  TEXT    NOT NULL,
        kcal_total     INTEGER NOT NULL,
        texto          TEXT    NOT NULL,
        UNIQUE(usuario_id, semana_inicio)
      );

CREATE TABLE preferencias_app(
        clave TEXT PRIMARY KEY,
        valor TEXT NOT NULL
      );

CREATE INDEX idx_registro_fecha ON registro_comida(fecha_hora);
