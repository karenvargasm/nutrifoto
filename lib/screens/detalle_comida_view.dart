import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:nutrifoto/controladores/comidas_controller.dart';
import 'package:nutrifoto/modelos/plato.dart';
import 'package:nutrifoto/screens/widgets_comida.dart';
import 'package:nutrifoto/utilidades/mensajes.dart';

/// Resultados de una comida guardada. Se abre después de guardar la foto
/// y al tocar una comida en Inicio o en Semana. Permite editarla o borrarla.
class DetalleComidaView extends ConsumerStatefulWidget {
  const DetalleComidaView({super.key, required this.registroId});
  final int registroId;

  @override
  ConsumerState<DetalleComidaView> createState() => _DetalleComidaViewState();
}

class _DetalleComidaViewState extends ConsumerState<DetalleComidaView> {
  bool _editando = false;
  bool _guardando = false;

  // Valores del formulario de edición.
  Plato? _plato;
  double _porciones = 1;
  String _tipo = 'almuerzo';

  void _empezarEdicion(DetalleComida d) {
    setState(() {
      _editando = true;
      _plato = d.plato;
      _porciones = d.registro.porciones;
      _tipo = d.registro.tipoComida;
    });
  }

  Future<void> _guardarCambios(DetalleComida d) async {
    final plato = _plato;
    if (plato == null) return;
    setState(() => _guardando = true);
    try {
      await ref.read(registrosControllerProvider).editar(
            registro: d.registro,
            plato: plato,
            porciones: _porciones,
            tipoComida: _tipo,
          );
      if (!mounted) return;
      setState(() => _editando = false);
      mostrarMensaje('Cambios guardados');
    } catch (e) {
      mostrarMensaje('No se pudieron guardar los cambios: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _eliminar(DetalleComida d) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Eliminar comida'),
        content: Text(
            '¿Eliminar "${d.plato.nombre}" de tu historial? No se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(contexto).pop(false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.of(contexto).pop(true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    final navegador = Navigator.of(context);
    try {
      await ref.read(registrosControllerProvider).eliminar(widget.registroId);
      mostrarMensaje('Comida eliminada');
      navegador.pop();
    } catch (e) {
      mostrarMensaje('No se pudo eliminar: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalle = ref.watch(detalleComidaProvider(widget.registroId));
    final datos = detalle.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar comida' : 'Resultados'),
        actions: [
          if (datos != null && !_editando) ...[
            IconButton(
              tooltip: 'Editar',
              onPressed: () => _empezarEdicion(datos),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Eliminar',
              onPressed: () => _eliminar(datos),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ],
      ),
      body: detalle.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No se pudo cargar la comida: $e',
                textAlign: TextAlign.center),
          ),
        ),
        data: (d) {
          if (d == null) {
            return const Center(child: Text('Esta comida ya no existe.'));
          }
          return _editando ? _formulario(d) : _vista(d);
        },
      ),
    );
  }

  Widget _vista(DetalleComida d) {
    final r = d.registro;
    final fecha = DateFormat("EEEE d 'de' MMMM, HH:mm", 'es').format(r.fechaHora);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        FotoComida(ruta: r.fotoPath, alto: 260),
        const SizedBox(height: 12),
        Text('${SelectorTipoComida.etiqueta(r.tipoComida)} · $fecha',
            style: Theme.of(context).textTheme.bodyMedium),
        if (r.confianza < 1)
          Text('Reconocido por el modelo con ${(r.confianza * 100).round()} % de confianza',
              style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        TarjetaNutricional(
          plato: d.plato,
          porciones: r.porciones,
          pie: Text('Porciones: x${r.porciones}'),
        ),
        const SizedBox(height: 16),
        TarjetaConsejo(texto: r.consejo ?? ''),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => _empezarEdicion(d),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Editar'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _eliminar(d),
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Eliminar'),
        ),
      ],
    );
  }

  Widget _formulario(DetalleComida d) {
    final platos = ref.watch(platosProvider).value ?? [d.plato];
    final plato = _plato ?? d.plato;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        FotoComida(ruta: d.registro.fotoPath, alto: 200),
        const SizedBox(height: 16),
        const Text('Plato', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownMenu<int>(
          key: ValueKey('plato-${plato.id}'),
          initialSelection: plato.id,
          expandedInsets: EdgeInsets.zero,
          enableFilter: true,
          requestFocusOnTap: true,
          label: const Text('Corrige el plato si el modelo se equivocó'),
          dropdownMenuEntries: [
            for (final p in platos)
              if (p.id != null)
                DropdownMenuEntry(value: p.id!, label: p.nombre),
          ],
          onSelected: (id) {
            if (id == null) return;
            final elegido = platos.firstWhere((p) => p.id == id);
            setState(() => _plato = elegido);
          },
        ),
        const SizedBox(height: 16),
        TarjetaNutricional(
          plato: plato,
          porciones: _porciones,
          pie: SelectorPorciones(
            valor: _porciones,
            alCambiar: (v) => setState(() => _porciones = v),
          ),
        ),
        const SizedBox(height: 16),
        SelectorTipoComida(
            valor: _tipo, alCambiar: (t) => setState(() => _tipo = t)),
        const SizedBox(height: 12),
        Text('Al guardar se recalculan las calorías y el consejo.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _guardando ? null : () => _guardarCambios(d),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Guardar cambios'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed:
              _guardando ? null : () => setState(() => _editando = false),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
