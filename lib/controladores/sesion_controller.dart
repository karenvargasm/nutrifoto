import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/providers.dart';
import 'package:nutrifoto/modelos/usuario.dart';

/// Perfil que está usando la app en este momento (null = nadie eligió perfil).
class SesionNotifier extends Notifier<Usuario?> {
  @override
  Usuario? build() => null;

  void iniciar(Usuario usuario) => state = usuario;

  void cerrar() => state = null;

  /// Cambia la meta diaria del perfil activo. Devuelve false si no es válida.
  Future<bool> actualizarMeta(int nuevaMeta) async {
    final perfil = state;
    if (perfil?.id == null || nuevaMeta < 800 || nuevaMeta > 6000) {
      return false;
    }
    await ref.read(usuarioRepositoryProvider).actualizarMeta(perfil!.id!, nuevaMeta);
    state = perfil.copyWith(metaKcal: nuevaMeta);
    return true;
  }
}

final sesionProvider =
    NotifierProvider<SesionNotifier, Usuario?>(SesionNotifier.new);
