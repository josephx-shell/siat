import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../repositories/tutoria_repository.dart';
import '../services/tutoria_service.dart';
import '../widgets/tarjeta_tutoria.dart';

/// Detalle de una tutoría del estudiante (GPE S6: adaptable + robusta).
///
/// Recibe la tutoría por el constructor. Si el estudiante la cancela, al volver
/// (flecha del AppBar o gesto del sistema) devuelve la tutoría actualizada con
/// `pop(valor)`; si no cambió nada, vuelve con `null`.
class DetalleTutoriaScreen extends StatefulWidget {
  final Tutoria tutoria;
  final TutoriaRepository? servicio;

  const DetalleTutoriaScreen({super.key, required this.tutoria, this.servicio});

  @override
  State<DetalleTutoriaScreen> createState() => _DetalleTutoriaScreenState();
}

class _DetalleTutoriaScreenState extends State<DetalleTutoriaScreen> {
  late final TutoriaRepository _servicio = widget.servicio ?? TutoriaService();

  /// Estado que cambia. Vive aquí, en el widget más bajo que lo necesita.
  late Tutoria _tutoria = widget.tutoria;
  bool _enviando = false;

  /// Hubo un cambio que la lista debe recibir.
  bool get _cambio => !identical(_tutoria, widget.tutoria);

  Future<void> _cancelar() async {
    final scheme = Theme.of(context).colorScheme;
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
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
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
        // GPE S6 · robustez: SafeArea en el body; nada bajo las barras del
        // sistema. Todo el contenido va dentro de scroll.
        body: SafeArea(
          // GPE S6 · DISEÑO ADAPTABLE · segunda pantalla (a elección).
          //
          // Herramienta de medida: `LayoutBuilder`.
          // `LayoutBuilder` mide el espacio REAL disponible para ESTE widget
          // (`constraints.maxWidth` de los constraints que le llegan), no el
          // ancho de la ventana: aquí importa si hay sitio al lado, ya que
          // el detalle puede vivir dentro de un panel, pestaña o split, no
          // solo a pantalla completa. `MediaQuery.sizeOf` mediría la ventana
          // y se equivocaría si este widget no ocupa todo el ancho.
          // (Contraste con MisTutoriasScreen, pantalla principal, que sí
          // necesita el ancho de ventana para decidir la navegación global.)
          //
          // Umbral 840 px = clase de tamaño de ventana `expanded` de
          // Material 3 / Android Window Size Classes (≥840). Justificación:
          // por debajo de 840 una sola columna legible (máx. ~líneas de
          // lectura cómodas); desde 840 sobra ancho y el detalle pasa a dos
          // columnas (datos de la tutoría | acciones), sin sacrificar el
          // scroll. Se re-evalúa en cada `build`; girar o redimensionar no
          // pierde el estado (`_tutoria`, `_enviando` viven en `State`).
          child: LayoutBuilder(
            builder: (context, constraints) {
              final dosColumnas = constraints.maxWidth >= 840;
              return _contenido(context, t, dosColumnas);
            },
          ),
        ),
      ),
    );
  }

  Widget _contenido(BuildContext context, Tutoria t, bool dosColumnas) {
    final scheme = Theme.of(context).colorScheme;

    final encabezado = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sin Row con ancho fijo: en letra al máximo el texto hace wrap y
        // la insignia baja de línea en vez de desbordarse.
        Text(t.materia, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        ChipEstado(tutoria: t),
        const SizedBox(height: 12),
        Text(t.tema, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );

    final datos = Column(
      children: [
        _Fila(icono: Icons.event, titulo: 'Fecha', valor: _fecha(t.inicio)),
        _Fila(
          icono: t.modalidad == 'Virtual' ? Icons.videocam : Icons.place,
          titulo: 'Modalidad',
          valor: '${t.modalidad} · ${t.duracionMin} min',
        ),
        _Fila(icono: Icons.person, titulo: 'Tutor', valor: t.docenteNombre),
        _Fila(icono: Icons.signal_cellular_alt, titulo: 'Dificultad', valor: t.nivelDificultad),
      ],
    );

    final acciones = <Widget>[
      if (t.sePuedeCancelar) ...[
        const SizedBox(height: 24),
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
            // Rol de error del esquema: contrasta en claro y oscuro.
            foregroundColor: scheme.error,
            side: BorderSide(color: scheme.error, width: 1.5),
            // Sin altura fija: crece con la letra grande; área táctil ≥48.
            minimumSize: const Size(48, 48),
          ),
        ),
      ],
    ];

    if (!dosColumnas) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            encabezado,
            const Divider(height: 32),
            datos,
            ...acciones,
          ],
        ),
      );
    }

    // Ancho expandido: dos columnas, cada una con scroll propio interno vía
    // scroll único de todo el contenido; nada se recorta.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: encabezado),
          const SizedBox(width: 32),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                datos,
                ...acciones,
              ],
            ),
          ),
        ],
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
    final scheme = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    // ListTile crece con la letra; sin altura fija no hay filas desbordadas.
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icono, color: scheme.onSurfaceVariant),
      // Texto secundario por rol: `onSurfaceVariant` (contraste medido).
      title: Text(titulo, style: texto.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
      subtitle: Text(valor, style: texto.bodyLarge),
    );
  }
}
