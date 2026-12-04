import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutrifoto/controladores/onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear perfil')),
      body: SafeArea(
        child: Form(
          key: controller.formKey,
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
              _campo(controller.nombreCtrl, 'Nombre',
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa tu nombre'
                      : null),
              Row(children: [
                Expanded(
                    child: _campo(controller.edadCtrl, 'Edad',
                        numero: true, validator: controller.validarEdad)),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(() => SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'M', label: Text('Hombre')),
                          ButtonSegment(value: 'F', label: Text('Mujer')),
                        ],
                        selected: {controller.sexo.value},
                        onSelectionChanged: (s) =>
                            controller.sexo.value = s.first,
                      )),
                ),
              ]),
              Row(children: [
                Expanded(
                    child: _campo(controller.pesoCtrl, 'Peso (kg)',
                        numero: true,
                        validator: (v) =>
                            controller.validarNumero(v, min: 25, max: 250))),
                const SizedBox(width: 12),
                Expanded(
                    child: _campo(controller.alturaCtrl, 'Altura (cm)',
                        numero: true,
                        validator: (v) =>
                            controller.validarNumero(v, min: 100, max: 230))),
              ]),
              const SizedBox(height: 8),
              const Text('¿Tienes alguna condición a cuidar?'),
              const SizedBox(height: 8),
              Obx(() => Wrap(
                    spacing: 8,
                    children: OnboardingController.condiciones.entries
                        .map((e) => ChoiceChip(
                              label: Text(e.value),
                              selected: controller.condicion.value == e.key,
                              onSelected: (_) =>
                                  controller.condicion.value = e.key,
                            ))
                        .toList(),
                  )),
              const SizedBox(height: 32),
              Obx(() => FilledButton(
                    onPressed:
                        controller.guardando.value ? null : controller.guardar,
                    child: const Text('Empezar'),
                  )),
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
        decoration: InputDecoration(
          labelText: label,
        ),
      ),
    );
  }
}
