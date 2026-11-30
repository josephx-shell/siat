import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../services/tutoria_service.dart';
import '../widgets/tarjeta_tutoria.dart';

/// Detalle de una tutoría del estudiante.
///
/// Recibe la tutoría por el constructor. Si el estudiante la cancela, al volver
/// (flecha del AppBar o gesto del sistema) devuelve la tutoría actualizada con
/// `pop(valor)`; si no cambió nada, vuelve con `null`.
class DetalleTutoriaScreen extends StatefulWidget {
  final Tutoria tutoria;
  final TutoriaService? servicio;

  const DetalleTutoriaScreen({super.key, required this.tutoria, this.servicio});

  @override
  State<DetalleTutoriaScreen> createState() => _DetalleTutoriaScreenState();
}

class _DetalleTutoriaScreenState extends State<DetalleTutoriaScreen> {
  late final TutoriaService _servicio = widget.servicio ?? TutoriaService();

  /// Estado que cambia. Vive aquí, en el widget más bajo que lo necesita.
  late Tutoria _tutoria = widget.tutoria;
  bool _enviando = false;

  /// Hubo un cambio que la lista debe recibir.
  bool get _cambio => !identical(_tutoria, widget.tutoria);

  Future<void> _cancelar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar la tutoría?'),
        content: Text('Se liberará el horario de ${_tutoria.materia} con '
            '${_tutoria.docenteNombre}.'),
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
      final actualizada = await _servicio.cancelarTutoria(_tutoria.id);
      if (!mounted) return; // el usuario pudo salir mientras se enviaba
      setState(() {
        _tutoria = actualizada;
        _enviando = false;
      });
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
    final t = _tutoria;
    return PopScope<Tutoria>(
      // Sin cambios: retroceso normal (la lista recibe null).
      // Con cambios: interceptamos el retroceso para devolver la tutoría.
      canPop: !_cambio,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_tutoria);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Detalle de la tutoría')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(t.materia,
                      style: Theme.of(context).textTheme.headlineSmall),
                ),
                ChipEstado(tutoria: t),
              ],
            ),
            const SizedBox(height: 12),
            Text(t.tema, style: Theme.of(context).textTheme.bodyLarge),
            const Divider(height: 32),
            _Fila(icono: Icons.event, titulo: 'Fecha', valor: _fecha(t.inicio)),
            _Fila(
              icono: t.modalidad == 'Virtual' ? Icons.videocam : Icons.place,
              titulo: 'Modalidad',
              valor: '${t.modalidad} · ${t.duracionMin} min',
            ),
            _Fila(icono: Icons.person, titulo: 'Tutor', valor: t.docenteNombre),
            _Fila(
                icono: Icons.signal_cellular_alt,
                titulo: 'Dificultad',
                valor: t.nivelDificultad),
            const SizedBox(height: 24),
            if (t.sePuedeCancelar)
              OutlinedButton.icon(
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
              ),
          ],
        ),
      ),
    );
  }

  static const _meses = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
    'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  static String _fecha(DateTime d) =>
      '${d.day} de ${_meses[d.month - 1]}, '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _Fila extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String valor;

  const _Fila({required this.icono, required this.titulo, required this.valor});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icono),
      title: Text(titulo, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      subtitle: Text(valor, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}
