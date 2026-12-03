import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../services/tutoria_service.dart';
import '../widgets/estados_vista.dart';
import '../widgets/tarjeta_tutoria.dart';
import 'detalle_tutoria_screen.dart';

/// Pantalla principal · "Mis tutorías" del estudiante (GPE S6: adaptable).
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

  /// Pestaña activa (0 = Mis tutorías, 1 = Ayuda).
  ///
  /// Vive en el `State`, no en el widget: pasar de NavigationBar a
  /// NavigationRail (o girar/redimensionar) NO reinicia la pestaña ni pierde
  /// lo que hay en pantalla. El `IndexedStack` mantiene vivos ambos hijos.
  int _destino = 0;

  /// Clave global en el `IndexedStack` (reto GPE S6): conserva el `State` de
  /// las pestañas al cambiar de `NavigationBar` a `NavigationRail`.
  final GlobalKey _pilaKey = GlobalKey();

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
    // GPE S6 · DISEÑO ADAPTABLE · pantalla principal (obligatoria).
    //
    // Herramienta de medida: `MediaQuery.sizeOf(context).width`.
    // Medimos el ancho de la VENTANA completa (no el espacio de este widget:
    // para eso se usa LayoutBuilder; ver DetalleTutoriaScreen). No se decide
    // por tipo de dispositivo (`Platform.isAndroid`, `kIsWeb`, tablet...) ni
    // por orientación: un teléfono en horizontal y una ventana angosta en
    // tablet se comportan igual que un teléfono vertical; lo único que
    // importa es cuántos píxeles hay disponibles AHORA.
    //
    // Umbral 600 px = clase de tamaño de ventana `compact` vs `medium` de
    // Material 3 / Android Window Size Classes (<600 compact; 600–839
    // medium; ≥840 expanded). Justificación: la NavigationRail necesita una
    // columna fija (~72–80 px) + etiquetas legibles a la izquierda Y el
    // contenido al lado; con menos de 600 px de ancho no caben ambos sin
    // apretar el contenido, así que la navegación va abajo (NavigationBar,
    // objetivos táctiles de 48 px por destino). Desde 600 px sobra ancho
    // horizontal y la navegación pasa a la izquierda (NavigationRail),
    // devolviendo alto útil a la lista. Se re-evalúa en cada `build`, así
    // que rotar o cambiar el tamaño de ventana recalcula sin perder estado.
    final anchoVentana = MediaQuery.sizeOf(context).width;
    final navegacionAmplia = anchoVentana >= 600;

    final appBar = AppBar(
      title: const Text('Mis tutorías'),
      actions: [
        if (widget.alCerrarSesion != null)
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: widget.alCerrarSesion,
          ),
      ],
    );

    // Índices de los destinos de navegación.
    final destinos = [
      const NavigationDestination(
        icon: Icon(Icons.event_note_outlined),
        selectedIcon: Icon(Icons.event_note),
        label: 'Tutorías',
      ),
      const NavigationDestination(
        icon: Icon(Icons.help_outline),
        selectedIcon: Icon(Icons.help),
        label: 'Ayuda',
      ),
    ];
    final destinosRiel = [
      const NavigationRailDestination(
        icon: Icon(Icons.event_note_outlined),
        selectedIcon: Icon(Icons.event_note),
        label: Text('Tutorías'),
      ),
      const NavigationRailDestination(
        icon: Icon(Icons.help_outline),
        selectedIcon: Icon(Icons.help),
        label: Text('Ayuda'),
      ),
    ];

    void alCambiarDestino(int i) => setState(() => _destino = i);

    // IndexedStack: cambiar de barra a riel no reconstruye los hijos desde
    // cero; no se pierde nada de lo que estaba en pantalla. (Reto GPE S6:
    // GlobalKey para conservar scroll/formularios entre pestañas.)
    final contenido = IndexedStack(
      // `GlobalKey` (reto GPE S6): al reestructurarse el cuerpo (Column ↔ Row)
      // al pasar de NavigationBar a NavigationRail —o al girar/redimensionar—,
      // Flutter reubica el MISMO elemento y conserva el `State` de todas las
      // pestañas (scroll, formularios, dato cargado); no se pierde nada.
      key: _pilaKey,
      index: _destino,
      children: [
        _construirLista(context),
        const _AyudaTab(),
      ],
    );

    // GPE S6 · robustez: SafeArea en el `body`. Nada queda debajo de la
    // barra de estado, la barra de navegación del sistema, la muesca o el
    // área segura de pantallas con esquinas redondeadas. (Android 15+
    // dibuja la app detrás de las barras del sistema.)
    if (navegacionAmplia) {
      return Scaffold(
        appBar: appBar,
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                // Con poco alto (horizontal + teclado + barras del sistema)
                // los destinos se desplazan en vez de desbordarse.
                scrollable: true,
                selectedIndex: _destino,
                onDestinationSelected: alCambiarDestino,
                labelType: NavigationRailLabelType.all,
                destinations: destinosRiel,
              ),
              const VerticalDivider(width: 1),
              Expanded(child: contenido),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: SafeArea(child: contenido),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _destino,
        onDestinationSelected: alCambiarDestino,
        destinations: destinos,
      ),
    );
  }

  /// Cuerpo de la pestaña «Tutorías»: lista remota con sus estados.
  Widget _construirLista(BuildContext context) {
    return FutureBuilder<void>(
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
          // ListView: con letra al máximo, horizontal o teclado abierto el
          // contenido se desplaza; nada queda recortado ni desbordado.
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
    );
  }
}

/// Segundo destino mínimo (el recorrido completo llega en otras semanas).
/// Sin colores propios: todo por roles del `ColorScheme` y `textTheme`.
class _AyudaTab extends StatelessWidget {
  const _AyudaTab();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.support_agent, size: 48, color: scheme.primary),
          const SizedBox(height: 16),
          Text('Soporte académico', style: texto.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Si tienes problemas con una tutoría, escribe a soporte académico '
            'de la UIDE con el código de la solicitud.',
            style: texto.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
