import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../services/tutoria_service.dart';

/// Botón «Cancelar tutoría» del detalle.
///
/// Es Stateful por un solo dato: [_enviando]. Solo lo usa este botón (para
/// mostrar el indicador y deshabilitarse), así que el estado se empuja aquí
/// y no reconstruye todo el detalle. Cuando la API responde, avisa al padre
/// con un callback (`ValueChanged<Tutoria>`).
class BotonCancelarTutoria extends StatefulWidget {
  final Tutoria tutoria;
  final TutoriaService servicio;
  final ValueChanged<Tutoria> onCancelada;

  const BotonCancelarTutoria({
    super.key,
    required this.tutoria,
    required this.servicio,
    required this.onCancelada,
  });

  @override
  State<BotonCancelarTutoria> createState() => _BotonCancelarTutoriaState();
}

class _BotonCancelarTutoriaState extends State<BotonCancelarTutoria> {
  bool _enviando = false;

  Future<void> _cancelar() async {
    final t = widget.tutoria;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar la tutoría?'),
        content: Text('Se liberará el horario de ${t.materia} con ${t.docenteNombre}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _enviando = true);
    try {
      final actualizada = await widget.servicio.cancelarTutoria(t.id);
      if (!mounted) return; // el usuario pudo salir mientras se enviaba
      setState(() => _enviando = false);
      widget.onCancelada(actualizada);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      // Deshabilitado mientras se envía: evita dos peticiones.
      onPressed: _enviando ? null : _cancelar,
      icon: _enviando
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.event_busy),
      label: Text(_enviando ? 'Cancelando…' : 'Cancelar tutoría'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.red,
        minimumSize: const Size.fromHeight(48),
      ),
    );
  }
}
