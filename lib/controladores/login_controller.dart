import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/providers.dart';
import 'package:nutrifoto/modelos/usuario.dart';

/// Perfiles guardados en el dispositivo (pantalla "¿Quién va a usar la app?").
/// Para recargar: `ref.invalidate(perfilesProvider)`.
final perfilesProvider = FutureProvider.autoDispose<List<Usuario>>(
    (ref) => ref.watch(usuarioRepositoryProvider).todos());
