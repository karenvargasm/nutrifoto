import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/helpers_db/plato_repository.dart';
import 'package:nutrifoto/helpers_db/preferencias_repository.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';
import 'package:nutrifoto/utilidades/asistente_nutricional_service.dart';
import 'package:nutrifoto/utilidades/clasificador_service.dart';

// Dependencias compartidas de toda la app.
// Riverpod crea cada una la primera vez que alguien la pide y la reutiliza.
// En las pruebas se pueden reemplazar con `overrideWithValue`.

final usuarioRepositoryProvider =
    Provider<UsuarioRepository>((ref) => UsuarioRepository());

final platoRepositoryProvider =
    Provider<PlatoRepository>((ref) => PlatoRepository());

final registroRepositoryProvider =
    Provider<RegistroRepository>((ref) => RegistroRepository());

final preferenciasRepositoryProvider =
    Provider<PreferenciasRepository>((ref) => PreferenciasRepository());

/// Consejos nutricionales locales (plantillas, sin internet).
final asistenteProvider = Provider<AsistenteNutricionalService>(
    (ref) => AsistenteNutricionalService());

/// IA predictiva: el modelo TFLite ya cargado. Se inyecta en main.dart con
/// `clasificadorProvider.overrideWithValue(...)`.
final clasificadorProvider = Provider<ClasificadorService>(
  (ref) => throw UnimplementedError(
      'clasificadorProvider se inyecta en main.dart con overrideWithValue'),
);

/// Tema guardado en la base de datos al abrir la app (se inyecta en main.dart).
final temaInicialProvider = Provider<ThemeMode>((ref) => ThemeMode.light);
