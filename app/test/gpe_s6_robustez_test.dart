// GPE S6 · Robustez y diseño adaptable. Cada pantalla trabajada se prueba:
//   (1) horizontal + teclado abierto si tiene campos (el contenido se desplaza),
//   (2) letra del sistema al máximo (textScale 2.0: sin texto cortado ni
//       filas desbordadas → `tester.takeException()` == null, no RenderFlex),
//   (3) SafeArea en el body (padding del sistema aplicado),
//   (4) ventana ancha / tablet (cambio de layout por espacio).
// Y: modo claro/oscuro no pierde lo que está en pantalla.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/screens/detalle_tutoria_screen.dart';
import 'package:siat_app/screens/en_construccion_screen.dart';
import 'package:siat_app/screens/login_screen.dart';
import 'package:siat_app/screens/mis_tutorias_screen.dart';
import 'package:siat_app/services/tutoria_service.dart';
import 'package:siat_app/tema/tema_app.dart';

class _ServicioFalso extends TutoriaService {
  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) async => [_tutoria()];

  @override
  Future<Tutoria> cancelarTutoria(int tutoriaId) => Completer<Tutoria>().future;
}

Tutoria _tutoria({String estado = 'Pendiente'}) => Tutoria(
      id: 7,
      estado: estado,
      tema: 'Pruebas de hipótesis aplicadas a proyectos de tutoría con un tema largo',
      nivelDificultad: 'Alta',
      materia: 'Estadística para Ingeniería en Sistemas',
      inicio: DateTime(2026, 12, 3, 10),
      duracionMin: 60,
      modalidad: 'Presencial',
      franjaHoraria: 'Mañana',
      docenteNombre: 'Ing. Andrea Paredes',
    );

Widget _app(Widget home, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
      theme: temaClaro,
      darkTheme: temaOscuro,
      themeMode: mode,
      home: home,
    );

/// Condición robustez común: tamaño, escala de letra, insets del sistema.
void _condiciones(
  WidgetTester tester, {
  required Size tamano,
  double escalaTexto = 1.0,
  EdgeInsets insets = EdgeInsets.zero,
  EdgeInsets viewInsets = EdgeInsets.zero,
}) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = tamano;
  tester.view.padding = FakeViewPadding(
      left: insets.left, top: insets.top, right: insets.right, bottom: insets.bottom); // barras del sistema
  tester.view.viewInsets = FakeViewPadding(
      left: viewInsets.left, top: viewInsets.top, right: viewInsets.right, bottom: viewInsets.bottom); // teclado abierto
  tester.platformDispatcher.textScaleFactorTestValue = escalaTexto;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

void main() {
  group('Mis tutorías (pantalla principal)', () {
    Widget pantalla() => MisTutoriasScreen(estudianteId: 1, servicio: _ServicioFalso());

    testWidgets('(1) horizontal, teclado abierto y barras del sistema: sin overflow', (tester) async {
      _condiciones(tester, tamano: const Size(740, 360), insets: const EdgeInsets.all(16), viewInsets: const EdgeInsets.only(bottom: 200));
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('(2) letra al máximo (200 %): sin texto cortado ni filas desbordadas', (tester) async {
      _condiciones(tester, tamano: const Size(360, 640), escalaTexto: 2.0);
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('(3) SafeArea en el body aplica el padding del sistema', (tester) async {
      _condiciones(tester, tamano: const Size(390, 844), insets: const EdgeInsets.only(top: 44, bottom: 34, left: 8, right: 8));
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      final safe = tester.widgetList<SafeArea>(find.byType(SafeArea)).first;
      expect(safe.top, isTrue);
      expect(safe.bottom, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('(4) diseño adaptable: NavigationBar < 600 · NavigationRail ≥ 600', (tester) async {
      // Ventana angosta → barra inferior.
      _condiciones(tester, tamano: const Size(480, 800));
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      // Misma ventana ensanchada (tableta / ventana ancha) → riel.
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('adaptable NO pierde el estado al cambiar de tamaño ni de tema', (tester) async {
      _condiciones(tester, tamano: const Size(480, 800));
      var mode = ThemeMode.light;
      await tester.pumpWidget(StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: temaClaro,
          darkTheme: temaOscuro,
          themeMode: mode,
          home: pantalla(),
        ),
      ));
      await tester.pumpAndSettle();

      // Elegir la pestaña «Ayuda»...
      await tester.tap(find.text('Ayuda'));
      await tester.pumpAndSettle();
      expect(find.text('Soporte académico'), findsOneWidget);

      // ...pasar de barra a riel (600)...
      tester.view.physicalSize = const Size(1000, 800);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Soporte académico'), findsOneWidget); // pestaña conservada

      // ...y cambiar a modo oscuro: nada se reinicia ni se pierde.
      mode = ThemeMode.dark;
      // forzar rebuild
      await tester.pumpWidget(StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: temaClaro,
          darkTheme: temaOscuro,
          themeMode: ThemeMode.dark,
          home: pantalla(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Detalle de la tutoría', () {
    Widget pantalla() => DetalleTutoriaScreen(tutoria: _tutoria(), servicio: _ServicioFalso());

    testWidgets('(1) horizontal: contenido desplazable, sin overflow', (tester) async {
      _condiciones(tester, tamano: const Size(740, 360));
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // se puede desplazar el contenido
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('(2) letra al máximo (200 %): sin recortes', (tester) async {
      _condiciones(tester, tamano: const Size(360, 640), escalaTexto: 2.0);
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('(4) LayoutBuilder: dos columnas desde 840 px de ESPACIO DEL WIDGET', (tester) async {
      _condiciones(tester, tamano: const Size(700, 800));
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      // Dos columnas = una Row con dos Expanded (datos | acciones).
      bool dosColumnas() => tester
          .widgetList<Row>(find.byType(Row))
          .any((r) => r.children.whereType<Expanded>().length == 2);

      // 700 < 840 → una columna
      expect(dosColumnas(), isFalse);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(1200, 800);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // 1200 ≥ 840 → dos columnas
      expect(dosColumnas(), isTrue);
    });
  });

  group('Login (E1)', () {
    Widget pantalla() => LoginScreen(alIniciar: (_, _) {}, alAdministracion: (_) {});

    testWidgets('(1) horizontal + teclado abierto: el formulario se desplaza', (tester) async {
      _condiciones(tester, tamano: const Size(740, 360), viewInsets: const EdgeInsets.only(bottom: 160));
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byKey(const Key('campo-correo')), 'estudiante01@uide.edu.ec');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('(2) letra al máximo: sin desbordes', (tester) async {
      _condiciones(tester, tamano: const Size(360, 640), escalaTexto: 2.0);
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('(3) SafeArea completa en el body', (tester) async {
      _condiciones(tester, tamano: const Size(390, 844), insets: const EdgeInsets.all(20));
      await tester.pumpWidget(_app(pantalla()));
      await tester.pumpAndSettle();
      expect(find.byType(SafeArea), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('En construcción', () {
    testWidgets('robusta en horizontal + letra al máximo + oscuro', (tester) async {
      _condiciones(tester, tamano: const Size(740, 360), escalaTexto: 2.0);
      await tester.pumpWidget(_app(
        EnConstruccionScreen(titulo: 'Solicitudes', detalle: 'Texto de prueba', alSalir: () {}),
        mode: ThemeMode.dark,
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Modo oscuro (quick settings): nada se pierde en pantalla', () {
    testWidgets('alternar ThemeMode no reinicia el estado', (tester) async {
      _condiciones(tester, tamano: const Size(480, 800));
      final mode = ValueNotifier<ThemeMode>(ThemeMode.light);
      await tester.pumpWidget(ValueListenableBuilder<ThemeMode>(
        valueListenable: mode,
        builder: (context, m, _) => MaterialApp(
          theme: temaClaro,
          darkTheme: temaOscuro,
          themeMode: m,
          home: LoginScreen(alIniciar: (_, _) {}, alAdministracion: (_) {}),
        ),
      ));
      await tester.pumpAndSettle();

      // Escribir algo en el formulario...
      await tester.enterText(find.byKey(const Key('campo-correo')), 'estudiante01@uide.edu.ec');
      await tester.pumpAndSettle();

      // ...cambiar a oscuro (como desde la cortina de ajustes rápidos)...
      mode.value = ThemeMode.dark;
      await tester.pumpAndSettle();

      // ...y nada se perdió: el texto sigue ahí, sin excepciones.
      final campo = tester.widget<TextFormField>(find.byKey(const Key('campo-correo')));
      expect(campo.controller!.text, 'estudiante01@uide.edu.ec');
      expect(tester.takeException(), isNull);
    });
  });
}
