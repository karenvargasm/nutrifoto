import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/providers.dart';

/// Modo claro / oscuro. La preferencia se guarda en SQLite.
class TemaNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(temaInicialProvider);

  Future<void> alternar() async {
    final nuevo = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await ref.read(preferenciasRepositoryProvider).guardarTema(nuevo);
    state = nuevo;
  }
}

final temaProvider =
    NotifierProvider<TemaNotifier, ThemeMode>(TemaNotifier.new);
