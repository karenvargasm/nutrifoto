import 'package:get/get.dart';

import 'package:nutrifoto/modelos/usuario.dart';

class SesionController extends GetxController {
  final perfil = Rxn<Usuario>();

  void iniciar(Usuario usuario) => perfil.value = usuario;

  void actualizar(Usuario usuario) => perfil.value = usuario;

  void cerrar() => perfil.value = null;
}
