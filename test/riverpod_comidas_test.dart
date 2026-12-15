import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nutrifoto/controladores/comidas_controller.dart';
import 'package:nutrifoto/controladores/historial_controller.dart';
import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/controladores/providers.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/helpers_db/database_helper.dart';
import 'package:nutrifoto/helpers_db/plato_repository.dart';
import 'package:nutrifoto/helpers_db/preferencias_repository.dart';
import 'package:nutrifoto/helpers_db/registro_repository.dart';
import 'package:nutrifoto/helpers_db/usuario_repository.dart';
import 'package:nutrifoto/menu.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/modelos/usuario.dart';

/// Pruebas del estado con Riverpod sobre una base SQLite en memoria.
void main() {
  late Database db;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('es');
  });

  setUp(() async {
    db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) => DatabaseHelper.crearEsquema(db),
      ),
    );
  });

  tearDown(() async => db.close());

  // Repositorios apuntando a la base en memoria (tipo inferido: List<Override>).
  repositorios() => [
        usuarioRepositoryProvider
            .overrideWithValue(UsuarioRepository(database: db)),
        platoRepositoryProvider.overrideWithValue(PlatoRepository(database: db)),
        registroRepositoryProvider
            .overrideWithValue(RegistroRepository(database: db)),
        preferenciasRepositoryProvider
            .overrideWithValue(PreferenciasRepository(database: db)),
      ];

  Future<Usuario> crearPerfil(ProviderContainer c) async {
    final repo = c.read(usuarioRepositoryProvider);
    final id = await repo.guardar(const Usuario(
      nombre: 'Karen',
      edad: 21,
      sexo: 'F',
      pesoKg: 58,
      alturaCm: 162,
      condicion: 'ninguna',
      metaKcal: 1800,
    ));
    final perfil = (await repo.porId(id))!;
    c.read(sesionProvider.notifier).iniciar(perfil);
    return perfil;
  }

  test('guardar, editar y eliminar una comida actualiza las listas', () async {
    final c = ProviderContainer(overrides: repositorios());
    addTearDown(c.dispose);
    final perfil = await crearPerfil(c);
    final platos = c.read(platoRepositoryProvider);
    final saltena = (await platos.porClave('saltena'))!;
    final silpancho = (await platos.porClave('silpancho'))!;

    // Las listas se mantienen escuchadas, como en la app.
    c.listen(comidasHoyProvider, (anterior, actual) {});
    c.listen(semanaProvider, (anterior, actual) {});
    expect(await c.read(comidasHoyProvider.future), isEmpty);

    // 1) Guardar después de la foto: aparece en Inicio y en Semana.
    final id = await c.read(registrosControllerProvider).guardar(
          RegistroComida(
            usuarioId: perfil.id!,
            platoId: saltena.id!,
            fechaHora: DateTime.now(),
            tipoComida: 'desayuno',
            confianza: 0.72,
            porciones: 1,
            kcalTotal: saltena.kcal,
            consejo: 'consejo original',
          ),
        );
    final hoy = await c.read(comidasHoyProvider.future);
    expect(hoy.single.nombrePlato, saltena.nombre);
    expect((await c.read(semanaProvider.future))!.registros, hasLength(1));

    // 2) Ver los resultados (la pantalla de detalle escucha este provider).
    c.listen(detalleComidaProvider(id), (anterior, actual) {});
    final detalle = (await c.read(detalleComidaProvider(id).future))!;
    expect(detalle.plato.id, saltena.id);

    // 3) Editar: el usuario corrige el plato, las porciones y el tipo.
    await c.read(registrosControllerProvider).editar(
          registro: detalle.registro,
          plato: silpancho,
          porciones: 1.5,
          tipoComida: 'almuerzo',
        );
    final editada = (await c.read(comidasHoyProvider.future)).single;
    expect(editada.platoId, silpancho.id);
    expect(editada.nombrePlato, silpancho.nombre);
    expect(editada.porciones, 1.5);
    expect(editada.tipoComida, 'almuerzo');
    expect(editada.kcalTotal, (silpancho.kcal * 1.5).round());
    expect(editada.confianza, 1.0, reason: 'el plato lo eligió el usuario');
    expect(editada.consejo, isNot('consejo original'));
    expect(editada.fechaHora, detalle.registro.fechaHora);

    // 4) Eliminar: desaparece de las listas.
    await c.read(registrosControllerProvider).eliminar(id);
    expect(await c.read(comidasHoyProvider.future), isEmpty);
    expect(await c.read(detalleComidaProvider(id).future), isNull);
  });

  test('editar sin cambiar el plato conserva la confianza del modelo',
      () async {
    final c = ProviderContainer(overrides: repositorios());
    addTearDown(c.dispose);
    final perfil = await crearPerfil(c);
    final chairo = (await c.read(platoRepositoryProvider).porClave('chairo'))!;
    final id = await c.read(registrosControllerProvider).guardar(
          RegistroComida(
            usuarioId: perfil.id!,
            platoId: chairo.id!,
            fechaHora: DateTime.now(),
            tipoComida: 'cena',
            confianza: 0.64,
            porciones: 1,
            kcalTotal: chairo.kcal,
          ),
        );
    c.listen(detalleComidaProvider(id), (anterior, actual) {});
    final d = (await c.read(detalleComidaProvider(id).future))!;
    await c.read(registrosControllerProvider).editar(
        registro: d.registro, plato: chairo, porciones: 0.5, tipoComida: 'cena');
    final r = (await c.read(registroRepositoryProvider).porId(id))!;
    expect(r.confianza, 0.64);
    expect(r.kcalTotal, (chairo.kcal * 0.5).round());
  });

  test('la meta diaria se valida y se guarda en el perfil activo', () async {
    final c = ProviderContainer(overrides: repositorios());
    addTearDown(c.dispose);
    await crearPerfil(c);
    final sesion = c.read(sesionProvider.notifier);
    expect(await sesion.actualizarMeta(100), isFalse);
    expect(await sesion.actualizarMeta(2100), isTrue);
    expect(c.read(sesionProvider)!.metaKcal, 2100);
  });

  test('tipo de comida según la hora', () {
    expect(tipoComidaPorHora(8), 'desayuno');
    expect(tipoComidaPorHora(13), 'almuerzo');
    expect(tipoComidaPorHora(16), 'merienda');
    expect(tipoComidaPorHora(20), 'cena');
  });

  testWidgets('el menú solo muestra Inicio y Semana (sin Dataset)',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: repositorios(),
      child: const MaterialApp(home: MenuPrincipal()),
    ));
    await tester.pump();

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Semana'), findsOneWidget);
    expect(find.text('Dataset'), findsNothing);
    expect(find.byType(NavigationDestination), findsNWidgets(2));

    await tester.tap(find.text('Semana'));
    await tester.pump();
    final contenedor =
        ProviderScope.containerOf(tester.element(find.byType(MenuPrincipal)));
    expect(contenedor.read(pestanaProvider), 1);
  });
}
