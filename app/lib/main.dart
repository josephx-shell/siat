import 'package:flutter/material.dart';

import 'models/usuario.dart';
import 'screens/en_construccion_screen.dart';
import 'screens/login_screen.dart';
import 'screens/mis_tutorias_screen.dart';
import 'sesion.dart';
import 'tema/tema_app.dart';

void main() => runApp(const SiatApp());

class SiatApp extends StatelessWidget {
  const SiatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SIAT-Loja',
      debugShowCheckedModeBanner: false,
      // Tema del proyecto · GPE S6: una sola semilla (color del cliente),
      // misma función para claro y oscuro.
      // `ThemeMode.system` sigue el modo del sistema (cortina de ajustes
      // rápidos); el cambio reconstruye los temas sin perder `State`.
      theme: temaClaro,
      darkTheme: temaOscuro,
      themeMode: ThemeMode.system,
      home: const _Inicio(),
    );
  }
}

/// Punto de entrada: E1 · Inicio de sesión y redirección según el rol.
class _Inicio extends StatelessWidget {
  const _Inicio();

  /// Tras iniciar sesión no se debe poder volver al login: pushReplacement.
  static void _irA(BuildContext context, Widget pantalla) {
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => pantalla));
  }

  /// Al cerrar sesión se borra toda la pila: el gesto atrás no debe volver
  /// a pantallas del usuario anterior.
  static void _cerrarSesion(BuildContext context) {
    Sesion.actual.cerrar();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const _Inicio()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      alIniciar: (ctx, usuario) => _irA(
        ctx,
        switch (usuario.rol) {
          Rol.estudiante => Builder(
              builder: (c) => MisTutoriasScreen(
                estudianteId: usuario.id,
                alCerrarSesion: () => _cerrarSesion(c),
              ),
            ),
          Rol.docente => Builder(
              builder: (c) => EnConstruccionScreen(
                titulo: 'Solicitudes',
                detalle: 'Hola, ${usuario.nombre}. El recorrido del tutor (T1–T5) '
                    'está en construcción.',
                alSalir: () => _cerrarSesion(c),
              ),
            ),
        },
      ),
      alAdministracion: (ctx) => _irA(
        ctx,
        Builder(
          builder: (c) => EnConstruccionScreen(
            titulo: 'Administración',
            detalle: 'El panel de administración (A1–A4) está en construcción.',
            alSalir: () => _cerrarSesion(c),
          ),
        ),
      ),
    );
  }
}
