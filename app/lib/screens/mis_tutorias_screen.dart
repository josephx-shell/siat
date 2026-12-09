import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/tutoria.dart';
import '../repositories/solicitud_repository.dart';
import '../repositories/tutoria_repository.dart';
import '../services/tutoria_service.dart';
import '../view_models/mis_tutorias_view_model.dart';
import '../widgets/estados_vista.dart';
import '../widgets/tarjeta_tutoria.dart';
import 'detalle_tutoria_screen.dart';
import 'solicitar_tutoria_screen.dart';

/// Pantalla principal · "Mis tutorías" del estudiante (GPE S6: adaptable).
///
/// Temporal hasta construir E2 · Inicio del Figma.
///
/// GTA S6 · ejes 3 y 5: la pantalla crea el [MisTutoriasViewModel] con un
/// `ChangeNotifierProvider` y le entrega el repositorio. La lista y su carga
/// viven en el view model; aquí solo queda el estado de la interfaz
/// (pestaña activa y cerrojo del doble toque).
class MisTutoriasScreen extends StatelessWidget {
  final int estudianteId;
  final TutoriaRepository? servicio;
  final SolicitudRepository? solicitudes;
  final VoidCallback? alCerrarSesion;

  const MisTutoriasScreen({
    super.key,
    required this.estudianteId,
    this.servicio,
    this.solicitudes,
    this.alCerrarSesion,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MisTutoriasViewModel(
        repositorio: servicio ?? TutoriaService(),
        estudianteId: estudianteId,
      )..cargar(),
      child: _MisTutoriasVista(
        estudianteId: estudianteId,
        solicitudes: solicitudes,
        alCerrarSesion: alCerrarSesion,
      ),
    );
  }
}

class _MisTutoriasVista extends StatefulWidget {
  final int estudianteId;
  final SolicitudRepository? solicitudes;
  final VoidCallback? alCerrarSesion;

  const _MisTutoriasVista({required this.estudianteId, this.solicitudes, this.alCerrarSesion});

  @override
  State<_MisTutoriasVista> createState() => _MisTutoriasVistaState();
}

class _MisTutoriasVistaState extends State<_MisTutoriasVista> {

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
  Future<void> abrirDetalle(Tutoria tutoria) async {
    if (_abriendoDetalle) return; // doble toque: un solo detalle
    _abriendoDetalle = true;
    // `read`: solo se usa el view model para actuar, no para redibujar.
    final vm = context.read<MisTutoriasViewModel>();
    final Tutoria? actualizada;
    try {
      actualizada = await Navigator.of(context).push<Tutoria>(
        MaterialPageRoute(
          builder: (_) => DetalleTutoriaScreen(tutoria: tutoria, servicio: vm.repositorio),
        ),
      );
    } finally {
      _abriendoDetalle = false; // el cerrojo se libera siempre
    }

    // La lista pudo cerrarse mientras el detalle estaba abierto.
    if (!mounted) return;
    if (actualizada == null) return; // volvió sin cambios
    final cambiada = actualizada;

    vm.reemplazar(cambiada); // el view model avisa y la lista se redibuja
    // El mensaje se muestra aquí, en la pantalla que sigue viva.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tutoría de ${cambiada.materia} ${cambiada.estado.toLowerCase()}')),
    );
  }

  /// HU-03 · Abre «Solicitar tutoría»; si vuelve con una tutoría, la agrega
  /// arriba en la lista y avisa con un SnackBar.
  Future<void> _solicitar() async {
    final vm = context.read<MisTutoriasViewModel>();
    final creada = await Navigator.of(context).push<Tutoria>(
      MaterialPageRoute(
        builder: (_) => SolicitarTutoriaScreen(
          estudianteId: widget.estudianteId,
          repositorio: widget.solicitudes,
        ),
      ),
    );
    if (!mounted || creada == null) return;
    vm.agregar(creada);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Solicitud enviada. ${creada.materia} queda pendiente de que el docente la acepte.'),
    ));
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

    final boton = _destino == 0
        ? FloatingActionButton.extended(
            onPressed: _solicitar,
            icon: const Icon(Icons.add),
            label: const Text('Solicitar tutoría'),
          )
        : null;

    // GPE S6 · robustez: SafeArea en el `body`. Nada queda debajo de la
    // barra de estado, la barra de navegación del sistema, la muesca o el
    // área segura de pantallas con esquinas redondeadas. (Android 15+
    // dibuja la app detrás de las barras del sistema.)
    if (navegacionAmplia) {
      return Scaffold(
        appBar: appBar,
        floatingActionButton: boton,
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
      floatingActionButton: boton,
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
    // `watch`: esta parte se redibuja cada vez que el view model avisa.
    final vm = context.watch<MisTutoriasViewModel>();
    final tutorias = vm.tutorias;
    return switch (vm.estado) {
      EstadoCarga.cargando => const EstadoCargando(),
      EstadoCarga.error => EstadoError(onReintentar: vm.cargar),
      EstadoCarga.listo when tutorias.isEmpty => EstadoVacio(onRecargar: vm.cargar),
      EstadoCarga.listo => RefreshIndicator(
          onRefresh: vm.cargar,
          // ListView: con letra al máximo, horizontal o teclado abierto el
          // contenido se desplaza; nada queda recortado ni desbordado.
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 88),
            itemCount: tutorias.length,
            itemBuilder: (_, i) => TarjetaTutoria(
              tutoria: tutorias[i],
              onTap: () => abrirDetalle(tutorias[i]),
            ),
          ),
        ),
    };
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
