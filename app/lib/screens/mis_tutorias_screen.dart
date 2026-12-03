import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../services/tutoria_service.dart';
import '../widgets/estados_vista.dart';
import '../widgets/lista_tutorias.dart';

/// Pantalla "Mis tutorías" del estudiante.
///
/// Temporal hasta construir E2 · Inicio del Figma.
///
/// Es Stateful por dos motivos: es dueña del servicio (cliente Dio), que crea
/// y libera en dispose, y guarda la carga en curso (_futuro), que decide qué
/// cuerpo se muestra. La lista ya cargada y sus cambios viven en ListaTutorias.
class MisTutoriasScreen extends StatefulWidget {
  final int estudianteId;
  final TutoriaService? servicio;
  final VoidCallback? alCerrarSesion;

  const MisTutoriasScreen({
    super.key,
    required this.estudianteId,
    this.servicio,
    this.alCerrarSesion,
  });

  @override
  State<MisTutoriasScreen> createState() => _MisTutoriasScreenState();
}

class _MisTutoriasScreenState extends State<MisTutoriasScreen> {
  late final TutoriaService _servicio = widget.servicio ?? TutoriaService();
  late Future<List<Tutoria>> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _cargar();
  }

  @override
  void dispose() {
    // Solo se cierra si lo creó esta pantalla (no el servicio falso de las pruebas).
    if (widget.servicio == null) _servicio.cerrar();
    super.dispose();
  }

  Future<List<Tutoria>> _cargar() =>
      _servicio.obtenerTutorias(estudianteId: widget.estudianteId);

  Future<void> _recargar() {
    setState(() => _futuro = _cargar());
    return _futuro;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis tutorías'),
        actions: [
          if (widget.alCerrarSesion != null)
            IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: widget.alCerrarSesion,
            ),
        ],
      ),
      body: FutureBuilder<List<Tutoria>>(
        future: _futuro,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const EstadoCargando();
          }
          if (snapshot.hasError) {
            return EstadoError(onReintentar: _recargar);
          }
          final tutorias = snapshot.data!;
          if (tutorias.isEmpty) {
            return EstadoVacio(onRecargar: _recargar);
          }
          return ListaTutorias(
            tutorias: tutorias,
            servicio: _servicio,
            onRecargar: _recargar,
          );
        },
      ),
    );
  }
}
