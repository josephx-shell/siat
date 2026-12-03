import 'package:flutter/material.dart';

import '../models/tutoria.dart';

/// Tarjeta de una tutoría (GPE S6: solo roles del `ColorScheme`).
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
              // Sin ancho fijo ni Row rígida: con letra al máximo hace wrap
              // y la insignia baja de línea; nada se recorta ni desborda.
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(t.materia, style: Theme.of(context).textTheme.titleMedium),
                  ChipEstado(tutoria: t),
                ],
              ),
              const SizedBox(height: 6),
              // Sin maxLines/ellipsis: con letra grande no se corta texto.
              Text(t.tema),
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
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: scheme.onSurfaceVariant),
        const SizedBox(width: 4),
        // `Flexible` + wrap: sin desbordes horizontales.
        Flexible(
          child: Text(texto, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ),
      ],
    );
  }
}

/// Estado de la solicitud; si ya pasó, muestra si asistió.
///
/// GPE S6: colores por roles del `ColorScheme`, en pares con contraste
/// (contenedor + `on...Container`), funciona en claro y oscuro. No usa
/// colores sueltos (ningún `Colors.*` ni color fijo escrito a mano).
class ChipEstado extends StatelessWidget {
  final Tutoria tutoria;

  const ChipEstado({super.key, required this.tutoria});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = tutoria;
    final (String texto, Color fondo, Color textoColor) = switch (t.asistio) {
      true => ('Asististe', scheme.tertiaryContainer, scheme.onTertiaryContainer),
      false => ('No asististe', scheme.errorContainer, scheme.onErrorContainer),
      null => switch (t.estado) {
          'Aceptada' => ('Aceptada', scheme.tertiaryContainer, scheme.onTertiaryContainer),
          'Reprogramada' => ('Reprogramada', scheme.primaryContainer, scheme.onPrimaryContainer),
          'Pendiente' => ('Pendiente', scheme.secondaryContainer, scheme.onSecondaryContainer),
          'Rechazada' => ('Rechazada', scheme.errorContainer, scheme.onErrorContainer),
          'Cancelada' => ('Cancelada', scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
          _ => (t.estado, scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
        },
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texto,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: textoColor, fontWeight: FontWeight.w600)),
    );
  }
}
