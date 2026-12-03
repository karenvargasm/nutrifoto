import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/fondos_pantalla/tema.dart';
import 'package:nutrifoto/screens/catalogo_view.dart';
import 'package:nutrifoto/screens/historial_view.dart';
import 'package:nutrifoto/screens/home_view.dart';

/// Menú principal con 3 pestañas: Inicio, Dataset y Semana.
class MenuPrincipal extends GetView<MenuPrincipalController> {
  const MenuPrincipal({super.key});

  static const _pantallas = <Widget>[
    HomeView(),
    CatalogoView(),
    HistorialView()
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() => Scaffold(
          body: IndexedStack(
              index: controller.indice.value, children: _pantallas),
          bottomNavigationBar: NavigationBar(
            selectedIndex: controller.indice.value,
            onDestinationSelected: controller.cambiar,
            indicatorColor: AppColors.verdeMenta,
            backgroundColor: Colors.white,
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Inicio'),
              NavigationDestination(
                  icon: Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: Icon(Icons.restaurant_menu),
                  label: 'Dataset'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Semana'),
            ],
          ),
        ));
  }
}
