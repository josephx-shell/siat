import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../screens/detalle_tutoria_screen.dart';
import '../services/tutoria_service.dart';
import 'tarjeta_tutoria.dart';

/// Lista de tutorías ya cargadas.
///
/// Es Stateful porque es dueña de la lista mientras la pantalla está abierta:
/// la recibe del padre al cargar (configuración) y la actualiza con lo que
/// devuelve el detalle (resultado del pop). Así, una tutoría cancelada solo
/// reconstruye esta lista y no la pantalla con su AppBar.
class ListaTutorias extends StatefulWidget {
  final List<Tutoria> tutorias;
  final TutoriaService servicio;
  final Future<void> Function() onRecargar;

  const ListaTutorias({
    super.key,
    required this.tutorias,
    required this.servicio,
    required this.onRecargar,
  });

  @override
  State<ListaTutorias> createState() => _ListaTutoriasState();
}

class _ListaTutoriasState extends State<ListaTutorias> {
  late List<Tutoria> _tutorias;

  /// Evita abrir dos detalles con un doble toque. No se dibuja, por eso
  /// cambia sin setState.
  bool _abriendoDetalle = false;

  @override
  void initState() {
    super.initState();
    _tutorias = widget.tutorias;
  }

  /// Si el padre recarga desde la API, llega una lista nueva: se reemplaza.
  @override
  void didUpdateWidget(covariant ListaTutorias oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.tutorias, widget.tutorias)) {
      _tutorias = widget.tutorias;
    }
  }

  Future<void> _abrirDetalle(Tutoria tutoria) async {
    if (_abriendoDetalle) return;
    _abriendoDetalle = true;

    final actualizada = await Navigator.of(context).push<Tutoria>(
      MaterialPageRoute(
        builder: (_) => DetalleTutoriaScreen(tutoria: tutoria, servicio: widget.servicio),
      ),
    );
    _abriendoDetalle = false;

    if (!mounted) return; // la lista pudo cerrarse mientras tanto
    if (actualizada == null) return; // volvió sin cambios

    // Lista nueva en vez de modificar la anterior: el cambio queda explícito.
    setState(() {
      _tutorias = [
        for (final t in _tutorias) t.id == actualizada.id ? actualizada : t,
      ];
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tutoría de ${actualizada.materia} ${actualizada.estado.toLowerCase()}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.onRecargar,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _tutorias.length,
        itemBuilder: (_, i) {
          final tutoria = _tutorias[i];
          return TarjetaTutoria(
            key: ValueKey(tutoria.id),
            tutoria: tutoria,
            onTap: () => _abrirDetalle(tutoria),
          );
        },
      ),
    );
  }
}
