import 'package:flutter/material.dart';

import '../models/tutoria.dart';

class TarjetaTutoria extends StatelessWidget {
  final Tutoria tutoria;
  final VoidCallback? onTap;

  const TarjetaTutoria({super.key, required this.tutoria, this.onTap});

  static const _meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  @override
  Widget build(BuildContext context) {
    final t = tutoria;
    final hora = '${t.inicio.hour.toString().padLeft(2, '0')}:'
        '${t.inicio.minute.toString().padLeft(2, '0')}';
    final fecha = '${t.inicio.day} ${_meses[t.inicio.month - 1]} · $hora';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(t.materia, style: Theme.of(context).textTheme.titleMedium),
                ),
                ChipEstado(tutoria: t),
              ],
            ),
            const SizedBox(height: 6),
            Text(t.tema, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                _Dato(icono: Icons.event, texto: fecha),
                _Dato(
                  icono: t.modalidad == 'Virtual' ? Icons.videocam : Icons.place,
                  texto: '${t.modalidad} · ${t.duracionMin} min',
                ),
                _Dato(icono: Icons.person, texto: t.docenteNombre),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  final IconData icono;
  final String texto;

  const _Dato({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: Colors.grey),
        const SizedBox(width: 4),
        Text(texto, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }
}

/// Estado de la solicitud; si ya pasó, muestra si asistió.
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
