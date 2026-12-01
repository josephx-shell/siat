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

  /// Contrato de navegación (Opción A de GPE S4): `abrirDetalle`.
  ///
  /// `Navigator.push` entrega el objeto por constructor; al volver recibe
  /// `Tutoria?` con `await`: la `Tutoria` actualizada si cambió algo o `null`
  /// si no. Se comprueba `context.mounted` antes de `setState` y antes del
  /// `SnackBar`. Mientras hay una navegación en curso, no abre otra.
  Future<void> abrirDetalle(Tutoria tutoria) => _abrirDetalle(tutoria);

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
    if (_abriendoDetalle) return; // doble toque: un solo detalle
    _abriendoDetalle = true;
    final Tutoria? actualizada;
    try {
      actualizada = await Navigator.of(context).push<Tutoria>(
        MaterialPageRoute(
          builder: (_) => DetalleTutoriaScreen(tutoria: tutoria, servicio: _servicio),
        ),
      );
    } finally {
      _abriendoDetalle = false; // el cerrojo se libera siempre
    }

    // La lista pudo cerrarse mientras el detalle estaba abierto.
    // En un State, `mounted` es `context.mounted`.
    if (!context.mounted || !mounted) return;
    if (actualizada == null) return; // volvió sin cambios
    final cambiada = actualizada;

    setState(() {
      final i = _tutorias.indexWhere((t) => t.id == cambiada.id);
      if (i != -1) _tutorias[i] = cambiada;
    });
    // El mensaje se muestra aquí, en la pantalla que sigue viva.
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tutoría de ${cambiada.materia} ${cambiada.estado.toLowerCase()}')),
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
                onTap: () => abrirDetalle(_tutorias[i]),
              ),
            ),
          );
        },
      ),
    );
  }
}
