import 'package:get/get.dart';
import 'package:nutrifoto/controladores/escaneo_binding.dart';
import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/controladores/login_binding.dart';
import 'package:nutrifoto/controladores/onboarding_binding.dart';
import 'package:nutrifoto/menu.dart';
import 'package:nutrifoto/screens/escaneo_view.dart';
import 'package:nutrifoto/screens/login_view.dart';
import 'package:nutrifoto/screens/onboarding_view.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

/// Cada pantalla tiene su Binding: GetX crea el controlador al entrar y lo libera al salir.
class AppPages {
  static final pages = <GetPage>[
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
      binding: LoginBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
        name: Routes.onboarding,
        page: () => const OnboardingView(),
        binding: OnboardingBinding(),
        transition: Transition.rightToLeft),
    GetPage(
        name: Routes.menu,
        page: () => const MenuPrincipal(),
        binding: MenuPrincipalBinding()),
    GetPage(
      name: Routes.escaneo,
      page: () => const EscaneoView(),
      binding: EscaneoBinding(),
      transition: Transition.downToUp,
    ),
  ];
}
