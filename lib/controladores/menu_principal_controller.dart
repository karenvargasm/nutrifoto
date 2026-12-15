import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pestaña activa del menú principal: 0 = Inicio, 1 = Semana.
class PestanaNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void cambiar(int indice) => state = indice;
}

final pestanaProvider =
    NotifierProvider<PestanaNotifier, int>(PestanaNotifier.new);
