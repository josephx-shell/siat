import 'package:flutter/material.dart';

import '../tema/tema_app.dart';

/// Pantalla temporal para los recorridos que aún no se construyen
/// (tutor: T1–T5 y administración: A1–A4 del Figma).
///
/// GPE S6: sin colores sueltos (roles del `ColorScheme` + `textTheme`),
/// `SafeArea` en el body y scroll para pasar horizontal / letra al máximo.
class EnConstruccionScreen extends StatelessWidget {
  final String titulo;
  final String detalle;
  final VoidCallback alSalir;

  const EnConstruccionScreen({
    super.key,
    required this.titulo,
    required this.detalle,
    required this.alSalir,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      // GPE S6 · robustez: SafeArea en el body + scroll; con letra al máximo
      // o pantalla horizontal el contenido se desplaza sin recortarse.
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SiatEspacio.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Rol `primary`, no color suelto: cambia bien en modo oscuro.
                Icon(Icons.construction, size: 64, color: scheme.primary),
                const SizedBox(height: SiatEspacio.s16),
                Text(detalle,
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: SiatEspacio.s24),
                OutlinedButton(onPressed: alSalir, child: const Text('Volver al inicio de sesión')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
