import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../services/tutoria_service.dart';
import '../widgets/estados_vista.dart';
import '../widgets/tarjeta_tutoria.dart';
import 'detalle_tutoria_screen.dart';

/// Pantalla "Mis tutorías" del estudiante.
///
/// Temporal hasta construir E2 · Inicio del Figma.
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
  late Future<void> _futuro;

  /// La lista vive aquí: es la dueña del dato y la que se actualiza al volver.
  List<Tutoria> _tutorias = [];

  /// Evita abrir dos detalles con un doble toque.
  bool _abriendoDetalle = false;

  @override
  void initState() {
    super.initState();
    _futuro = _cargar();
  }

  Future<void> _cargar() async {
    final lista = await _servicio.obtenerTutorias(estudianteId: widget.estudianteId);
    _tutorias = lista;
  }

  void _recargar() => setState(() => _futuro = _cargar());

  Future<void> _abrirDetalle(Tutoria tutoria) async {
    if (_abriendoDetalle) return;
    _abriendoDetalle = true;

    final actualizada = await Navigator.of(context).push<Tutoria>(
      MaterialPageRoute(
        builder: (_) => DetalleTutoriaScreen(tutoria: tutoria, servicio: _servicio),
      ),
    );
    _abriendoDetalle = false;

    // En un State, `mounted` es el equivalente de context.mounted.
    if (!mounted) return; // la lista pudo cerrarse mientras tanto
    if (actualizada == null) return; // volvió sin cambios

    setState(() {
      final i = _tutorias.indexWhere((t) => t.id == actualizada.id);
      if (i != -1) _tutorias[i] = actualizada;
    });
    // El mensaje se muestra aquí, en la pantalla que sigue viva.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tutoría de ${actualizada.materia} ${actualizada.estado.toLowerCase()}')),
    );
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
      body: FutureBuilder<void>(
        future: _futuro,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const EstadoCargando();
          }
          if (snapshot.hasError) {
            return EstadoError(onReintentar: _recargar);
          }
          if (_tutorias.isEmpty) {
            return EstadoVacio(onRecargar: _recargar);
          }
          return RefreshIndicator(
            onRefresh: () async => _recargar(),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _tutorias.length,
              itemBuilder: (_, i) => TarjetaTutoria(
                tutoria: _tutorias[i],
                onTap: () => _abrirDetalle(_tutorias[i]),
              ),
            ),
          );
        },
      ),
    );
  }
}
