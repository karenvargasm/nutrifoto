import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:nutrifoto/controladores/comidas_controller.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/controladores/tema_controller.dart';
import 'package:nutrifoto/modelos/registro_comida.dart';
import 'package:nutrifoto/modelos/usuario.dart';
import 'package:nutrifoto/reportes/anillo_calorias.dart';
import 'package:nutrifoto/utilidades/mensajes.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

enum _AccionCuenta { cambiarPerfil, cambiarTema }

class HomeView extends ConsumerWidget {
  const HomeView({super.key});

  void _cambiarPerfil(BuildContext context, WidgetRef ref) {
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.login, (_) => false);
    ref.read(sesionProvider.notifier).cerrar();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = DateFormat("EEEE d 'de' MMMM", 'es').format(DateTime.now());
    final colores = Theme.of(context).colorScheme;
    final usuario = ref.watch(sesionProvider);
    final comidas = ref.watch(comidasHoyProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('NutriFoto',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          PopupMenuButton<_AccionCuenta>(
            tooltip: 'Perfil y apariencia',
            icon: CircleAvatar(
              radius: 17,
              backgroundColor: colores.primaryContainer,
              foregroundColor: colores.onPrimaryContainer,
              child: Text(_iniciales(usuario?.nombre ?? 'Perfil'),
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            onSelected: (accion) async {
              switch (accion) {
                case _AccionCuenta.cambiarPerfil:
                  _cambiarPerfil(context, ref);
                  break;
                case _AccionCuenta.cambiarTema:
                  await ref.read(temaProvider.notifier).alternar();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: _AccionCuenta.cambiarPerfil,
                child: ListTile(
                  leading: Icon(Icons.people_alt_outlined),
                  title: Text('Cambiar persona'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _AccionCuenta.cambiarTema,
                child: ListTile(
                  leading: Icon(Theme.of(context).brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined),
                  title: Text(Theme.of(context).brightness == Brightness.dark
                      ? 'Usar modo claro'
                      : 'Usar modo oscuro'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'nutrifoto-analizar-comida',
        onPressed: () => Navigator.of(context).pushNamed(Routes.escaneo),
        backgroundColor: colores.primary,
        foregroundColor: colores.onPrimary,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('Analizar comida'),
      ),
      body: usuario == null
          ? const SizedBox.shrink()
          : comidas.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('No se pudieron cargar tus comidas: $e',
                      textAlign: TextAlign.center),
                ),
              ),
              data: (registrosHoy) => RefreshIndicator(
                onRefresh: () => ref.refresh(comidasHoyProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
                  children: [
                    Text(hoy, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Hola, ${usuario.nombre}',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 18),
                    _resumenDelDia(context, ref, usuario, registrosHoy),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Comidas de hoy',
                              style: Theme.of(context).textTheme.titleLarge),
                        ),
                        Text('${registrosHoy.length}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: colores.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (registrosHoy.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(Icons.no_meals_outlined,
                                  size: 38, color: colores.secondary),
                              const SizedBox(height: 10),
                              const Text(
                                'Aún no registraste comidas.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Toca “Analizar comida” para tomar o elegir una foto.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ...registrosHoy.map((r) => _tarjetaComida(context, r)),
                  ],
                ),
              ),
            ),
    );
  }

  /// Una comida de la lista. Al tocarla se abren sus resultados para verlos o editarlos.
  Widget _tarjetaComida(BuildContext context, RegistroComida r) {
    final colores = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: r.id == null
            ? null
            : () => Navigator.of(context)
                .pushNamed(Routes.detalle, arguments: r.id),
        leading: CircleAvatar(
          backgroundColor: colores.secondaryContainer,
          foregroundColor: colores.onSecondaryContainer,
          child: Icon(r.esFrito
              ? Icons.local_fire_department_rounded
              : Icons.restaurant_rounded),
        ),
        title: Text(r.nombrePlato ?? 'Plato',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
            '${r.tipoComida} · ${DateFormat.Hm().format(r.fechaHora)} · x${_porciones(r.porciones)}'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${r.kcalTotal} kcal',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: colores.onSurfaceVariant),
        ]),
      ),
    );
  }

  String _porciones(double p) =>
      p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString();

  Widget _resumenDelDia(BuildContext context, WidgetRef ref, Usuario usuario,
      List<RegistroComida> registrosHoy) {
    final colores = Theme.of(context).colorScheme;
    final kcalHoy = registrosHoy.fold<int>(0, (s, r) => s + r.kcalTotal);
    final meta = usuario.metaKcal;
    final progreso = meta <= 0 ? 0.0 : (kcalHoy / meta).clamp(0.0, 1.0);
    return Card(
      color: colores.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final anillo = AnilloCalorias(
              consumidas: kcalHoy,
              restantes: meta - kcalHoy,
              progreso: progreso,
            );
            final detalles = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tu meta diaria',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 2),
                Text('$meta kcal',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        )),
                const SizedBox(height: 4),
                Text('$kcalHoy kcal consumidas'),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _editarMeta(context, ref, meta),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Cambiar meta'),
                ),
              ],
            );
            if (constraints.maxWidth < 300) {
              return Column(
                children: [
                  anillo,
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerLeft, child: detalles),
                ],
              );
            }
            return Row(
              children: [
                anillo,
                const SizedBox(width: 16),
                Expanded(child: detalles),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _editarMeta(
      BuildContext context, WidgetRef ref, int metaActual) async {
    final campo = TextEditingController(text: '$metaActual');
    final formulario = GlobalKey<FormState>();
    final nuevaMeta = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Meta diaria de calorías'),
        content: Form(
          key: formulario,
          child: TextFormField(
            controller: campo,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Calorías por día',
              suffixText: 'kcal',
            ),
            validator: (valor) {
              final numero = int.tryParse((valor ?? '').trim());
              if (numero == null) return 'Ingresa un número entero.';
              if (numero < 800 || numero > 6000) {
                return 'Elige un valor entre 800 y 6000.';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (formulario.currentState!.validate()) {
                Navigator.of(context).pop(int.parse(campo.text.trim()));
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formulario.currentState!.validate()) {
                Navigator.of(context).pop(int.parse(campo.text.trim()));
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    campo.dispose();
    if (nuevaMeta == null) return;
    final guardada =
        await ref.read(sesionProvider.notifier).actualizarMeta(nuevaMeta);
    if (!guardada) mostrarMensaje('No se pudo actualizar la meta.');
  }

  String _iniciales(String nombre) {
    final palabras = nombre.trim().split(RegExp(r'\s+'));
    if (palabras.isEmpty || palabras.first.isEmpty) return 'U';
    return palabras.length == 1
        ? palabras.first.substring(0, 1).toUpperCase()
        : '${palabras.first.substring(0, 1)}${palabras.last.substring(0, 1)}'
            .toUpperCase();
  }
}
