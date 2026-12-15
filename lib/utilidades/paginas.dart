import 'package:flutter/material.dart';

import 'package:nutrifoto/menu.dart';
import 'package:nutrifoto/screens/detalle_comida_view.dart';
import 'package:nutrifoto/screens/escaneo_view.dart';
import 'package:nutrifoto/screens/login_view.dart';
import 'package:nutrifoto/screens/onboarding_view.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

/// Pantallas de la app. Riverpod maneja el estado; el Navigator, la navegación.
class AppPages {
  static final Map<String, WidgetBuilder> rutas = {
    Routes.login: (_) => const LoginView(),
    Routes.onboarding: (_) => const OnboardingView(),
    Routes.menu: (_) => const MenuPrincipal(),
    Routes.escaneo: (_) => const EscaneoView(),
  };

  /// Rutas que reciben argumentos.
  static Route<dynamic>? generar(RouteSettings settings) {
    final id = settings.arguments;
    if (settings.name == Routes.detalle && id is int) {
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => DetalleComidaView(registroId: id),
      );
    }
    return null;
  }
}
