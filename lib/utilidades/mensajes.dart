import 'package:flutter/material.dart';

/// Permite mostrar avisos (SnackBar) desde cualquier pantalla.
final mensajesKey = GlobalKey<ScaffoldMessengerState>();

void mostrarMensaje(String texto) {
  final mensajero = mensajesKey.currentState;
  if (mensajero == null) return;
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}
