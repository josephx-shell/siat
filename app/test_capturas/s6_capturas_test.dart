// GPE S6 · Capturas por pantalla trabajada (4 mínimo por pantalla):
//   claro · oscuro · horizontal · letra al máximo (200 %) + tableta/ventana ancha.
//
//   flutter test test_capturas/s6_capturas_test.dart --update-goldens
//
// Salida: docs/capturas/s6/<pantalla>-<variante>.png
// Usa la fuente Inter incluida en assets/fonts y datos ficticios.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/models/usuario.dart';
import 'package:siat_app/screens/detalle_tutoria_screen.dart';
import 'package:siat_app/screens/en_construccion_screen.dart';
import 'package:siat_app/screens/login_screen.dart';
import 'package:siat_app/screens/mis_tutorias_screen.dart';
import 'package:siat_app/services/auth_service.dart';
import 'package:siat_app/services/tutoria_service.dart';
import 'package:siat_app/tema/tema_app.dart';

class _Servicio extends TutoriaService {
  final Future<List<Tutoria>> Function() respuesta;
  _Servicio(this.respuesta);
  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) => respuesta();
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
  _t(4, 'Estructuras de Datos', 'Árboles binarios de búsqueda', 'Pendiente', DateTime(2026, 12, 2, 16),
      modalidad: 'Virtual', docente: 'Ing. Carlos Jaramillo'),
  _t(3, 'Estadística', 'Pruebas de hipótesis para el proyecto', 'Aceptada', DateTime(2026, 11, 30, 10)),
  _t(2, 'Estadística', 'Distribución normal', 'Aceptada', DateTime(2026, 11, 20, 10), asistio: false),
  _t(1, 'Programación I', 'Recursividad y ejercicios de la prueba 2', 'Aceptada', DateTime(2026, 11, 17, 16),
      modalidad: 'Virtual', docente: 'Ing. Carlos Jaramillo', asistio: true),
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
  setUpAll(_cargarFuentes);

  Future<void> capturar(
    WidgetTester tester,
    Widget pantalla,
    String nombre, {
    ThemeMode modo = ThemeMode.light,
    Size tamano = const Size(390, 844),
    double escalaTexto = 1.0,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = tamano * 2;
    tester.platformDispatcher.textScaleFactorTestValue = escalaTexto;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaClaro,
      darkTheme: temaOscuro,
      themeMode: modo,
      home: pantalla,
    ));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('../../docs/capturas/s6/$nombre.png'));
  }

  // Las cuatro variantes obligatorias por pantalla.
  const variantes = <String, (ThemeMode, Size, double)>{
    'claro': (ThemeMode.light, Size(390, 844), 1.0),
    'oscuro': (ThemeMode.dark, Size(390, 844), 1.0),
    'horizontal': (ThemeMode.light, Size(844, 390), 1.0),
    'letra-maxima': (ThemeMode.light, Size(390, 844), 2.0),
    'tableta': (ThemeMode.light, Size(1280, 800), 1.0),
  };

  group('E1 · Inicio de sesión', () {
    Widget p() => LoginScreen(servicio: _AuthNada(), alIniciar: (_, _) {}, alAdministracion: (_) {});
    for (final v in variantes.entries) {
      testWidgets('e1-login-${v.key}', (t) async {
        await capturar(t, p(), 'e1-login-${v.key}', modo: v.value.$1, tamano: v.value.$2, escalaTexto: v.value.$3);
      });
    }
  });

  group('Pantalla principal · Mis tutorías', () {
    Widget p() => MisTutoriasScreen(estudianteId: 1, servicio: _Servicio(() async => _datos));
    for (final v in variantes.entries) {
      testWidgets('mis-tutorias-${v.key}', (t) async {
        await capturar(t, p(), 'mis-tutorias-${v.key}', modo: v.value.$1, tamano: v.value.$2, escalaTexto: v.value.$3);
      });
    }
  });

  group('Detalle de la tutoría', () {
    Widget p() => DetalleTutoriaScreen(
        tutoria: _t(3, 'Estadística', 'Pruebas de hipótesis para el proyecto', 'Aceptada', DateTime(2026, 12, 3, 10)),
        servicio: _Servicio(() async => _datos));
    for (final v in variantes.entries) {
      testWidgets('detalle-${v.key}', (t) async {
        await capturar(t, p(), 'detalle-${v.key}', modo: v.value.$1, tamano: v.value.$2, escalaTexto: v.value.$3);
      });
    }
  });

  group('En construcción', () {
    Widget p() => EnConstruccionScreen(titulo: 'Solicitudes', detalle: 'Recorrido en construcción.', alSalir: () {});
    for (final v in variantes.entries) {
      testWidgets('en-construccion-${v.key}', (t) async {
        await capturar(t, p(), 'en-construccion-${v.key}', modo: v.value.$1, tamano: v.value.$2, escalaTexto: v.value.$3);
      });
    }
  });
}
