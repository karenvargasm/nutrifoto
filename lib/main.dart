import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nutrifoto/controladores/initial_binding.dart';
import 'package:nutrifoto/utilidades/paginas.dart';
import 'package:nutrifoto/utilidades/rutas.dart';
import 'package:nutrifoto/fondos_pantalla/tema.dart';
import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';
import 'package:nutrifoto/utilidades/clasificador_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');

  if (kIsWeb) {
    runApp(const _WebNoCompatible());
    return;
  }

  // En Windows / Linux / macOS SQLite funciona con FFI (en Android e iOS no hace falta).
  if (defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Abre (o crea) la BD local y carga los platos base la primera vez.
  await DatabaseHelper.instance.database;

  // Si ya hay perfil, entra directo al inicio; si no, al onboarding.
  final hayUsuario = await UsuarioRepository().obtenerActual() != null;

  // Carga el modelo TFLite (si falla, la pantalla de análisis muestra el error).
  final clasificador = await ClasificadorService.crear();
  debugPrint(!clasificador.disponible
      ? 'NutriFoto: modelo NO disponible. ${clasificador.error}'
      : 'NutriFoto: modelo TFLite cargado (${clasificador.clases.length} clases)');

  runApp(NutriFotoApp(
      rutaInicial: hayUsuario ? Routes.menu : Routes.onboarding,
      clasificador: clasificador));
}

class _WebNoCompatible extends StatelessWidget {
  const _WebNoCompatible();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.desktop_windows, size: 64),
                SizedBox(height: 16),
                Text(
                  'NutriFoto no está disponible en navegador.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8),
                Text(
                  'Ejecuta la aplicación en Windows o Android.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NutriFotoApp extends StatelessWidget {
  const NutriFotoApp(
      {super.key, required this.rutaInicial, required this.clasificador});
  final String rutaInicial;
  final ClasificadorService clasificador;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'NutriFoto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      initialBinding: InitialBinding(clasificador),
      initialRoute: rutaInicial,
      getPages: AppPages.pages,
      locale: const Locale('es'),
    );
  }
}
