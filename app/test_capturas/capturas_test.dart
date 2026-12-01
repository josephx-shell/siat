// Genera las capturas de pantalla para el informe (docs/capturas/).
//
//   flutter test test_capturas --update-goldens
//
// Usa la fuente Inter incluida en assets/fonts y datos ficticios.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/models/usuario.dart';
import 'package:siat_app/screens/login_screen.dart';
import 'package:siat_app/screens/mis_tutorias_screen.dart';
import 'package:siat_app/services/auth_service.dart';
import 'package:siat_app/services/tutoria_service.dart';
import 'package:siat_app/tema/siat_tema.dart';

class _Servicio extends TutoriaService {
  final Future<List<Tutoria>> Function() respuesta;
  _Servicio(this.respuesta);

  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) => respuesta();

  @override
  Future<Tutoria> cancelarTutoria(int tutoriaId) async {
    final t = _datos.firstWhere((t) => t.id == tutoriaId);
    return _t(t.id, t.materia, t.tema, 'Cancelada', t.inicio,
        modalidad: t.modalidad, docente: t.docenteNombre);
  }
}

class _AuthNada extends AuthService {
  @override
  Future<Usuario> iniciarSesion(String correo, String clave) => Completer<Usuario>().future;
}

Tutoria _t(int id, String materia, String tema, String estado, DateTime inicio,
        {String modalidad = 'Presencial', String docente = 'Ing. Andrea Paredes', bool? asistio}) =>
    Tutoria(
      id: id,
      estado: estado,
      tema: tema,
      nivelDificultad: 'Media',
      materia: materia,
      inicio: inicio,
      duracionMin: 60,
      modalidad: modalidad,
      franjaHoraria: 'Mañana',
      docenteNombre: docente,
      asistio: asistio,
    );

final _datos = [
  _t(4, 'Estructuras de Datos', 'Árboles binarios de búsqueda', 'Pendiente',
      DateTime(2026, 12, 2, 16), modalidad: 'Virtual', docente: 'Ing. Carlos Jaramillo'),
  _t(3, 'Estadística', 'Pruebas de hipótesis para el proyecto', 'Aceptada',
      DateTime(2026, 11, 30, 10)),
  _t(2, 'Estadística', 'Distribución normal', 'Aceptada', DateTime(2026, 11, 20, 10),
      asistio: false),
  _t(1, 'Programación I', 'Recursividad y ejercicios de la prueba 2', 'Aceptada',
      DateTime(2026, 11, 17, 16), modalidad: 'Virtual', docente: 'Ing. Carlos Jaramillo',
      asistio: true),
];

Future<void> _cargarFuentes() async {
  final inter = FontLoader('Inter');
  for (final peso in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(rootBundle.load('assets/fonts/Inter-$peso.ttf'));
  }
  await inter.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/flutter';
  final iconos = FontLoader('MaterialIcons')
    ..addFont(File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytes()
        .then((b) => ByteData.view(b.buffer)));
  await iconos.load();
}

void main() {
  setUpAll(() async {
    await _cargarFuentes();
  });

  Future<void> capturar(WidgetTester tester, Widget pantalla, String nombre,
      {bool esperar = true}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaSiat(),
      home: pantalla,
    ));
    if (esperar) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../../docs/capturas/$nombre.png'));
  }

  testWidgets('E1 · Inicio de sesión', (t) async {
    await capturar(
        t,
        LoginScreen(servicio: _AuthNada(), alIniciar: (_, _) {}, alAdministracion: (_) {}),
        'e1-login');
  });

  testWidgets('Mis tutorías · cargando', (t) async {
    await capturar(
        t,
        MisTutoriasScreen(
            estudianteId: 1, servicio: _Servicio(() => Completer<List<Tutoria>>().future)),
        'joseph-carga',
        esperar: false);
  });

  testWidgets('Mis tutorías · error', (t) async {
    await capturar(
        t,
        MisTutoriasScreen(
            estudianteId: 1, servicio: _Servicio(() async => throw Exception('sin red'))),
        'joseph-error');
  });

  testWidgets('Mis tutorías · vacío', (t) async {
    await capturar(t, MisTutoriasScreen(estudianteId: 1, servicio: _Servicio(() async => [])),
        'joseph-vacio');
  });

  testWidgets('Mis tutorías · con datos', (t) async {
    await capturar(
        t, MisTutoriasScreen(estudianteId: 1, servicio: _Servicio(() async => _datos)),
        'joseph-datos');
  });

  testWidgets('GPE S4 · lista → detalle → cancelar → volver', (t) async {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaSiat(),
      home: MisTutoriasScreen(estudianteId: 1, servicio: _Servicio(() async => [..._datos])),
    ));
    await t.pumpAndSettle();
    Future<void> foto(String nombre) => expectLater(
        find.byType(MaterialApp), matchesGoldenFile('../../docs/capturas/$nombre.png'));

    await t.tap(find.text('Estructuras de Datos'));
    await t.pumpAndSettle();
    await foto('s4-1-detalle');

    await t.tap(find.text('Cancelar tutoría'));
    await t.pumpAndSettle();
    await foto('s4-2-confirmar');

    await t.tap(find.text('Sí, cancelar'));
    await t.pumpAndSettle();
    await foto('s4-3-cancelada');

    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await foto('s4-4-lista-actualizada');
  });
}
