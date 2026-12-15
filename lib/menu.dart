import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/screens/historial_view.dart';
import 'package:nutrifoto/screens/home_view.dart';

/// Menú principal con 2 pestañas: Inicio y Semana.
class MenuPrincipal extends ConsumerWidget {
  const MenuPrincipal({super.key});

  static const _pantallas = <Widget>[HomeView(), HistorialView()];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indice = ref.watch(pestanaProvider);
    return Scaffold(
      body: IndexedStack(index: indice, children: _pantallas),
      bottomNavigationBar: NavigationBar(
        selectedIndex: indice,
        onDestinationSelected: ref.read(pestanaProvider.notifier).cambiar,
        indicatorColor: Theme.of(context).colorScheme.primaryContainer,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Semana'),
        ],
      ),
    );
  }
}
