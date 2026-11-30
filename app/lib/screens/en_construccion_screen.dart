import 'package:flutter/material.dart';

import '../tema/siat_tema.dart';

/// Pantalla temporal para los recorridos que aún no se construyen
/// (tutor: T1–T5 y administración: A1–A4 del Figma).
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
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(SiatEspacio.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.construction, size: 64, color: SiatColores.primario),
              const SizedBox(height: SiatEspacio.s16),
              Text(detalle, textAlign: TextAlign.center, style: SiatTexto.cuerpoL),
              const SizedBox(height: SiatEspacio.s24),
              OutlinedButton(onPressed: alSalir, child: const Text('Volver al inicio de sesión')),
            ],
          ),
        ),
      ),
    );
  }
}
