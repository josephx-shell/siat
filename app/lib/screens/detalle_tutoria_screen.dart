import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../services/tutoria_service.dart';
import '../utils/formato_fecha.dart';
import '../widgets/boton_cancelar_tutoria.dart';
import '../widgets/chip_estado.dart';

/// Detalle de una tutoría del estudiante.
///
/// Recibe la tutoría por el constructor. Si el estudiante la cancela, al volver
/// (flecha del AppBar o gesto del sistema) devuelve la tutoría actualizada con
/// `pop(valor)`; si no cambió nada, vuelve con `null`.
///
/// Es Stateful por la tutoría actual (_tutoria): la usan el chip, las filas,
/// el botón y PopScope. El «enviando» bajó a BotonCancelarTutoria.
class DetalleTutoriaScreen extends StatefulWidget {
  final Tutoria tutoria;
  final TutoriaService? servicio;

  const DetalleTutoriaScreen({super.key, required this.tutoria, this.servicio});

  @override
  State<DetalleTutoriaScreen> createState() => _DetalleTutoriaScreenState();
}

class _DetalleTutoriaScreenState extends State<DetalleTutoriaScreen> {
  late final TutoriaService _servicio = widget.servicio ?? TutoriaService();

  late Tutoria _tutoria = widget.tutoria;

  /// Hubo un cambio que la lista debe recibir.
  bool get _cambio => !identical(_tutoria, widget.tutoria);

  @override
  void dispose() {
    // Solo se cierra si lo creó esta pantalla; el de la lista lo cierra la lista.
    if (widget.servicio == null) _servicio.cerrar();
    super.dispose();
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
                  child: Text(t.materia, style: Theme.of(context).textTheme.headlineSmall),
                ),
                ChipEstado(tutoria: t),
              ],
            ),
            const SizedBox(height: 12),
            Text(t.tema, style: Theme.of(context).textTheme.bodyLarge),
            const Divider(height: 32),
            _Fila(icono: Icons.event, titulo: 'Fecha', valor: fechaLarga(t.inicio)),
            _Fila(
              icono: t.modalidad == 'Virtual' ? Icons.videocam : Icons.place,
              titulo: 'Modalidad',
              valor: '${t.modalidad} · ${t.duracionMin} min',
            ),
            _Fila(icono: Icons.person, titulo: 'Tutor', valor: t.docenteNombre),
            _Fila(icono: Icons.signal_cellular_alt, titulo: 'Dificultad', valor: t.nivelDificultad),
            const SizedBox(height: 24),
            if (t.sePuedeCancelar)
              BotonCancelarTutoria(
                tutoria: t,
                servicio: _servicio,
                onCancelada: (actualizada) => setState(() => _tutoria = actualizada),
              ),
          ],
        ),
      ),
    );
  }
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
