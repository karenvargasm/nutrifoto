import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:nutrifoto/reportes/anillo_calorias.dart';
import 'package:nutrifoto/controladores/home_controller.dart';

enum _AccionCuenta { cambiarPerfil, cambiarTema }

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final hoy = DateFormat("EEEE d 'de' MMMM", 'es').format(DateTime.now());
    final colores = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('NutriFoto',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          PopupMenuButton<_AccionCuenta>(
            tooltip: 'Perfil y apariencia',
            icon: Obx(() {
              final nombre = controller.usuario.value?.nombre ?? 'Perfil';
              return CircleAvatar(
                radius: 17,
                backgroundColor: colores.primaryContainer,
                foregroundColor: colores.onPrimaryContainer,
                child: Text(_iniciales(nombre),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
              );
            }),
            onSelected: (accion) async {
              switch (accion) {
                case _AccionCuenta.cambiarPerfil:
                  controller.cambiarPerfil();
                  break;
                case _AccionCuenta.cambiarTema:
                  await controller.alternarTema();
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
        onPressed: controller.escanear,
        backgroundColor: colores.primary,
        foregroundColor: colores.onPrimary,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('Analizar comida'),
      ),
      body: Obx(() {
        if (controller.cargando.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final nombre = controller.usuario.value?.nombre ?? '';
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: RefreshIndicator(
            key: ValueKey(
                '${controller.usuario.value?.id}-${controller.registrosHoy.length}'),
            onRefresh: controller.cargar,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              children: [
                Text(hoy, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  'Hola, $nombre',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 18),
                _resumenDelDia(context),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text('Comidas de hoy',
                          style: Theme.of(context).textTheme.titleLarge),
                    ),
                    Text('${controller.registrosHoy.length}',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: colores.onSurfaceVariant,
                                )),
                  ],
                ),
                const SizedBox(height: 10),
                if (controller.registrosHoy.isEmpty)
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
                ...controller.registrosHoy.map((r) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: colores.secondaryContainer,
                          foregroundColor: colores.onSecondaryContainer,
                          child: Icon(r.esFrito
                              ? Icons.local_fire_department_rounded
                              : Icons.restaurant_rounded),
                        ),
                        title: Text(r.nombrePlato ?? 'Plato',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${r.tipoComida} · ${DateFormat.Hm().format(r.fechaHora)}'),
                        trailing: Text('${r.kcalTotal} kcal',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    )),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _resumenDelDia(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Card(
      color: colores.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final anillo = AnilloCalorias(
              consumidas: controller.kcalHoy,
              restantes: controller.kcalRestantes,
              progreso: controller.progreso,
            );
            final detalles = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tu meta diaria',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 2),
                Text('${controller.meta} kcal',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        )),
                const SizedBox(height: 4),
                Text('${controller.kcalHoy} kcal consumidas'),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _editarMeta(context),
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

  Future<void> _editarMeta(BuildContext context) async {
    final campo = TextEditingController(text: '${controller.meta}');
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
    final guardada = await controller.actualizarMeta(nuevaMeta);
    if (!guardada && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo actualizar la meta.')),
      );
    }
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
