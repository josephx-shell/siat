import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/screens/mis_tutorias_screen.dart';
import 'package:siat_app/services/tutoria_service.dart';

class _ServicioFalso extends TutoriaService {
  final Future<List<Tutoria>> Function() respuesta;
  _ServicioFalso(this.respuesta);

  @override
  Future<List<Tutoria>> obtenerTutorias({String estudianteId = 'EST-001'}) => respuesta();
}

Widget _app(TutoriaService s) => MaterialApp(home: MisTutoriasScreen(servicio: s));

void main() {
  testWidgets('muestra la lista con el riesgo de inasistencia', (tester) async {
    await tester.pumpWidget(_app(_ServicioFalso(() async => [
          Tutoria(
            id: 'TUT-1',
            fecha: DateTime(2026, 12, 3),
            carrera: 'Ingeniería de Software',
            materia: 'Estadística',
            estado: 'Aceptada',
            riesgoInasistencia: 0.72,
          ),
        ])));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Estadística'), findsOneWidget);
    expect(find.text('72 %'), findsOneWidget);
    expect(find.text('Riesgo alto'), findsOneWidget);
  });

  testWidgets('muestra el estado vacío', (tester) async {
    await tester.pumpWidget(_app(_ServicioFalso(() async => [])));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes tutorías'), findsOneWidget);
  });

  testWidgets('muestra el error y permite reintentar', (tester) async {
    await tester.pumpWidget(
        _app(_ServicioFalso(() async => throw Exception('Sin conexión'))));
    await tester.pumpAndSettle();
    expect(find.text('No pudimos cargar tus tutorías'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
