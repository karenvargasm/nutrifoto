import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutrifoto/controladores/menu_principal_controller.dart';
import 'package:nutrifoto/controladores/onboarding_controller.dart';
import 'package:nutrifoto/utilidades/mensajes.dart';
import 'package:nutrifoto/utilidades/rutas.dart';

class OnboardingView extends ConsumerStatefulWidget {
  const OnboardingView({super.key});

  @override
  ConsumerState<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends ConsumerState<OnboardingView> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _edad = TextEditingController();
  final _peso = TextEditingController();
  final _altura = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    _edad.dispose();
    _peso.dispose();
    _altura.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    final error = await ref.read(onboardingProvider.notifier).guardar(
          nombre: _nombre.text,
          edad: _edad.text,
          peso: _peso.text,
          altura: _altura.text,
        );
    if (!mounted) return;
    if (error != null) {
      mostrarMensaje(error);
      return;
    }
    ref.read(pestanaProvider.notifier).cambiar(0);
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.menu, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(onboardingProvider);
    final acciones = ref.read(onboardingProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Crear perfil')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 16),
              Icon(Icons.camera_alt_rounded,
                  size: 56, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text('Tu perfil,\ntu experiencia',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text(
                  'Cuéntanos un poco de ti para personalizar tus metas y consejos.'),
              const SizedBox(height: 24),
              _campo(_nombre, 'Nombre',
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa tu nombre'
                      : null),
              Row(children: [
                Expanded(
                    child: _campo(_edad, 'Edad',
                        numero: true,
                        validator: OnboardingNotifier.validarEdad)),
                const SizedBox(width: 12),
                Expanded(
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'M', label: Text('Hombre')),
                      ButtonSegment(value: 'F', label: Text('Mujer')),
                    ],
                    selected: {estado.sexo},
                    onSelectionChanged: (s) => acciones.elegirSexo(s.first),
                  ),
                ),
              ]),
              Row(children: [
                Expanded(
                    child: _campo(_peso, 'Peso (kg)',
                        numero: true,
                        validator: (v) => OnboardingNotifier.validarNumero(v,
                            min: 25, max: 250))),
                const SizedBox(width: 12),
                Expanded(
                    child: _campo(_altura, 'Altura (cm)',
                        numero: true,
                        validator: (v) => OnboardingNotifier.validarNumero(v,
                            min: 100, max: 230))),
              ]),
              const SizedBox(height: 8),
              const Text('¿Tienes alguna condición a cuidar?'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: OnboardingNotifier.condiciones.entries
                    .map((e) => ChoiceChip(
                          label: Text(e.value),
                          selected: estado.condicion == e.key,
                          onSelected: (_) => acciones.elegirCondicion(e.key),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: estado.guardando ? null : _guardar,
                child: const Text('Empezar'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tus registros se guardan en este dispositivo. La guía no reemplaza a un nutricionista.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _campo(TextEditingController c, String label,
      {bool numero = false, String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        validator: validator,
        keyboardType: numero
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.name,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
