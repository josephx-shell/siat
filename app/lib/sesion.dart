import 'models/usuario.dart';

/// Usuario que inició sesión.
///
/// Por ahora es un objeto global simple; en la semana 13 se reemplaza por
/// Provider o Riverpod (hito de Programación Móvil).
class Sesion {
  Sesion._();
  static final Sesion actual = Sesion._();

  Usuario? usuario;

  bool get iniciada => usuario != null;

  void cerrar() => usuario = null;
}
