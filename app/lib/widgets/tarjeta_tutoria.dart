import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../utils/formato_fecha.dart';
import 'chip_estado.dart';

export 'chip_estado.dart';

/// Tarjeta de una tutoría en la lista. Stateless: muestra una Tutoria
/// inmutable y avisa el toque al padre con un callback.
class TarjetaTutoria extends StatelessWidget {
  final Tutoria tutoria;
  final VoidCallback? onTap;

  const TarjetaTutoria({super.key, required this.tutoria, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = tutoria;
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
                  _Dato(icono: Icons.event, texto: fechaCorta(t.inicio)),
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
