import 'package:flutter/material.dart';

import '../models/tutoria.dart';

/// Estado de la solicitud; si ya pasó, muestra si asistió.
///
/// Lo usan la tarjeta de la lista y el detalle, por eso vive en su propio
/// archivo. Es Stateless: todo sale de la tutoría que recibe.
class ChipEstado extends StatelessWidget {
  final Tutoria tutoria;

  const ChipEstado({super.key, required this.tutoria});

  @override
  Widget build(BuildContext context) {
    final t = tutoria;
    final (texto, color) = switch (t.asistio) {
      true => ('Asististe', Colors.teal),
      false => ('No asististe', Colors.deepOrange),
      null => switch (t.estado) {
          'Aceptada' => ('Aceptada', Colors.teal),
          'Reprogramada' => ('Reprogramada', Colors.indigo),
          'Pendiente' => ('Pendiente', Colors.amber.shade800),
          'Rechazada' => ('Rechazada', Colors.red),
          'Cancelada' => ('Cancelada', Colors.blueGrey),
          _ => (t.estado, Colors.grey),
        },
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }
}
