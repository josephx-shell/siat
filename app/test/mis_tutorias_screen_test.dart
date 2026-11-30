import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/screens/mis_tutorias_screen.dart';
import 'package:siat_app/services/tutoria_service.dart';

class _ServicioFalso extends TutoriaService {
  final Future<List<Tutoria>> Function() respuesta;
  _ServicioFalso(this.respuesta);

  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) => respuesta();
}

Widget _app(TutoriaService s) => MaterialApp(home: MisTutoriasScreen(estudianteId: 1, servicio: s));

Tutoria _tutoria({String estado = 'Aceptada', bool? asistio}) => Tutoria(
      id: 1,
      estado: estado,
      tema: 'Pruebas de hipótesis',
      nivelDificultad: 'Alta',
      materia: 'Estadística',
      inicio: DateTime(2026, 12, 3, 10),
      duracionMin: 60,
      modalidad: 'Presencial',
      franjaHoraria: 'Mañana',
      docenteNombre: 'Ing. Andrea Paredes',
      asistio: asistio,
    );

void main() {
  testWidgets('muestra la lista con el estado de cada tutoría', (tester) async {
    await tester.pumpWidget(_app(_ServicioFalso(() async => [
          _tutoria(estado: 'Pendiente'),
          _tutoria(asistio: false),
        ])));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Estadística'), findsNWidgets(2));
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('No asististe'), findsOneWidget);
    expect(find.text('Ing. Andrea Paredes'), findsNWidgets(2));
  });

  testWidgets('muestra el estado vacío', (tester) async {
    await tester.pumpWidget(_app(_ServicioFalso(() async => [])));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes tutorías programadas'), findsOneWidget);
  });

  testWidgets('muestra el error y permite reintentar', (tester) async {
    await tester.pumpWidget(
        _app(_ServicioFalso(() async => throw Exception('Sin conexión'))));
    await tester.pumpAndSettle();
    expect(find.text('No pudimos cargar tus datos'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
