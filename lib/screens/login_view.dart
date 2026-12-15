import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/login_controller.dart';
import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/controladores/sesion_controller.dart';
import 'package:nutrifoto/modelos/usuario.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

class LoginView extends ConsumerWidget {
  const LoginView({super.key});

  void _seleccionar(BuildContext context, WidgetRef ref, Usuario perfil) {
    ref.read(sesionProvider.notifier).iniciar(perfil);
    ref.read(pestanaProvider.notifier).cambiar(0);
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.menu, (_) => false);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ref.watch(perfilesProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 40),
                      const SizedBox(height: 12),
                      Text('No se pudieron cargar los perfiles: $e',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(perfilesProvider),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Volver a intentar'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (perfiles) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                children: [
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.restaurant_rounded,
                          size: 38, color: colors.primary),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'NutriFoto',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '¿Quién va a usar la app?',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 24),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: perfiles.isEmpty
                        ? const Padding(
                            key: ValueKey('sin-perfiles'),
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              'Crea un perfil para empezar a registrar tus comidas.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : Column(
                            key: const ValueKey('perfiles'),
                            children: [
                              for (final perfil in perfiles)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Card(
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 6),
                                      leading: CircleAvatar(
                                        backgroundColor:
                                            colors.secondaryContainer,
                                        foregroundColor:
                                            colors.onSecondaryContainer,
                                        child: Text(_iniciales(perfil.nombre)),
                                      ),
                                      title: Text(
                                        perfil.nombre,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      subtitle: const Text(
                                          'Perfil guardado en este dispositivo'),
                                      trailing: const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 16),
                                      onTap: () =>
                                          _seleccionar(context, ref, perfil),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(Routes.onboarding),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Crear perfil'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cada perfil mantiene su propia meta e historial. '
                    'No requiere contraseña y los datos permanecen solo en este dispositivo.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              );
              },
            ),
          ),
        ),
      ),
    );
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
