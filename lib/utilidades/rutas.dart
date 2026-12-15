/// Nombres de las rutas de la app (navegación con el Navigator de Flutter).
abstract class Routes {
  static const login = '/login';
  static const onboarding = '/onboarding';
  static const menu = '/menu'; // menú principal: Inicio · Semana
  static const escaneo = '/escaneo';
  static const detalle = '/detalle'; // argumento: id de la comida (int)
}
