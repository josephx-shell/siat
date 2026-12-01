import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/screens/detalle_tutoria_screen.dart';
import 'package:siat_app/screens/mis_tutorias_screen.dart';
import 'package:siat_app/services/tutoria_service.dart';

Tutoria _tutoria({String estado = 'Pendiente'}) => Tutoria(
      id: 7,
      estado: estado,
      tema: 'Pruebas de hipótesis',
      nivelDificultad: 'Alta',
      materia: 'Estadística',
      inicio: DateTime.now().add(const Duration(days: 3)),
      duracionMin: 60,
      modalidad: 'Presencial',
      franjaHoraria: 'Mañana',
      docenteNombre: 'Ing. Andrea Paredes',
    );

class _ServicioFalso extends TutoriaService {
  Completer<Tutoria>? cancelacion;

  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) async =>
      [_tutoria()];

  @override
  Future<Tutoria> cancelarTutoria(int tutoriaId) {
    cancelacion = Completer<Tutoria>();
    return cancelacion!.future;
  }
}

Future<_ServicioFalso> _abrirLista(WidgetTester tester) async {
  final servicio = _ServicioFalso();
  await tester.pumpWidget(
      MaterialApp(home: MisTutoriasScreen(estudianteId: 1, servicio: servicio)));
  await tester.pumpAndSettle();
  return servicio;
}

Future<void> _cancelarEnDetalle(WidgetTester tester, _ServicioFalso s) async {
  await tester.tap(find.text('Cancelar tutoría'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sí, cancelar'));
  await tester.pump();
  // Mientras se envía, el botón está deshabilitado.
  expect(find.text('Cancelando…'), findsOneWidget);
  s.cancelacion!.complete(_tutoria(estado: 'Cancelada'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('doble toque rápido abre un solo detalle', (tester) async {
    await _abrirLista(tester);
    // Dos toques en el mismo frame, antes de que empiece la transición.
    final tarjeta = tester.widget<InkWell>(find.byType(InkWell).first);
    tarjeta.onTap!();
    tarjeta.onTap!();
    await tester.pumpAndSettle();
    expect(find.byType(DetalleTutoriaScreen), findsOneWidget);
    // Al volver hay una sola pantalla de detalle que cerrar.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(DetalleTutoriaScreen), findsNothing);
  });

  testWidgets('volver sin cambios (flecha) deja la lista igual', (tester) async {
    await _abrirLista(tester);
    await tester.tap(find.text('Estadística'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(DetalleTutoriaScreen), findsNothing);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('cancelar y volver con la flecha actualiza la lista', (tester) async {
    final s = await _abrirLista(tester);
    await tester.tap(find.text('Estadística'));
    await tester.pumpAndSettle();
    await _cancelarEnDetalle(tester, s);
    expect(find.text('Cancelada'), findsOneWidget); // se ve en el detalle

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(DetalleTutoriaScreen), findsNothing);
    expect(find.text('Cancelada'), findsOneWidget); // y llegó a la lista
    expect(find.text('Tutoría de Estadística cancelada'), findsOneWidget);
  });

  testWidgets('cancelar y volver con el gesto del sistema también', (tester) async {
    final s = await _abrirLista(tester);
    await tester.tap(find.text('Estadística'));
    await tester.pumpAndSettle();
    await _cancelarEnDetalle(tester, s);

    await tester.binding.handlePopRoute(); // botón/gesto atrás de Android
    await tester.pumpAndSettle();
    expect(find.byType(DetalleTutoriaScreen), findsNothing);
    expect(find.text('Cancelada'), findsOneWidget);
  });

  testWidgets('girar el teléfono conserva el cambio', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 600);
    addTearDown(tester.view.reset);

    final s = await _abrirLista(tester);
    await tester.tap(find.text('Estadística'));
    await tester.pumpAndSettle();
    await _cancelarEnDetalle(tester, s);
    expect(find.text('Cancelada'), findsOneWidget);

    // Rotación a horizontal: mismo State, el cambio se conserva.
    tester.view.physicalSize = const Size(600, 800);
    await tester.pumpAndSettle();
    expect(find.byType(DetalleTutoriaScreen), findsOneWidget);
    expect(find.text('Cancelada'), findsOneWidget);

    // Y al volver, la lista sigue con el cambio.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Cancelada'), findsOneWidget);
  });

  testWidgets('salir antes de que responda la API no da error', (tester) async {
    final s = await _abrirLista(tester);
    await tester.tap(find.text('Estadística'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar tutoría'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí, cancelar'));
    await tester.pump();

    await tester.tap(find.byType(BackButton)); // sale mientras se envía
    await tester.pumpAndSettle();
    s.cancelacion!.complete(_tutoria(estado: 'Cancelada'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DetalleTutoriaScreen), findsNothing);
  });
}
