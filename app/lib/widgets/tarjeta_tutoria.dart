import 'package:flutter/material.dart';

import '../models/tutoria.dart';

class TarjetaTutoria extends StatelessWidget {
  final Tutoria tutoria;

  const TarjetaTutoria({super.key, required this.tutoria});

  static const _meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  @override
  Widget build(BuildContext context) {
    final t = tutoria;
    final fecha = '${t.fecha.day} ${_meses[t.fecha.month - 1]} ${t.fecha.year}';
    final detalle = [
      fecha,
      if (t.franjaHoraria != null) t.franjaHoraria!,
      if (t.modalidad != null) t.modalidad!,
      if (t.duracionMin != null) '${t.duracionMin!.round()} min',
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.materia, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(detalle, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(t.estado),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            _IndicadorRiesgo(tutoria: t),
          ],
        ),
      ),
    );
  }
}

/// Muestra la predicción del modelo de IA: probabilidad de inasistencia.
class _IndicadorRiesgo extends StatelessWidget {
  final Tutoria tutoria;

  const _IndicadorRiesgo({required this.tutoria});

  @override
  Widget build(BuildContext context) {
    final (color, texto) = switch (tutoria.nivelRiesgo) {
      NivelRiesgo.alto => (Colors.deepOrange, 'Riesgo alto'),
      NivelRiesgo.medio => (Colors.amber.shade800, 'Riesgo medio'),
      NivelRiesgo.bajo => (Colors.teal, 'Riesgo bajo'),
      NivelRiesgo.desconocido => (Colors.grey, 'Sin predicción'),
    };
    final p = tutoria.riesgoInasistencia;

    return Column(
      children: [
        Text(
          p == null ? '—' : '${(p * 100).round()} %',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
        ),
        Text(texto, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}
