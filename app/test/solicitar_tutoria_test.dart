import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/horario.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/repositories/solicitud_repository.dart';
import 'package:siat_app/repositories/tutoria_repository.dart';
import 'package:siat_app/screens/mis_tutorias_screen.dart';
import 'package:siat_app/screens/solicitar_tutoria_screen.dart';
import 'package:siat_app/view_models/mis_tutorias_view_model.dart' show EstadoCarga;
import 'package:siat_app/view_models/solicitar_tutoria_view_model.dart';

Horario _horario(int id, String materia, {int dias = 2}) => Horario(
      id: id,
      docenteNombre: 'Ing. Andrea Paredes',
      materia: materia,
      inicio: DateTime.now().add(Duration(days: dias)),
      duracionMin: 60,
      modalidad: 'Presencial',
      franjaHoraria: 'Mañana',
    );

Tutoria _creada(Horario h, String tema) => Tutoria(
      id: 99,
      estado: 'Pendiente',
      tema: tema,
      nivelDificultad: 'Alta',
      materia: h.materia,
      inicio: h.inicio,
      duracionMin: h.duracionMin,
      modalidad: h.modalidad,
      franjaHoraria: h.franjaHoraria,
      docenteNombre: h.docenteNombre,
    );

/// Repositorio falso: sin red. [errorAlSolicitar] simula una respuesta del backend.
class _RepoFalso implements SolicitudRepository {
  List<Horario> horarios;
  ErrorSolicitud? errorAlSolicitar;
  final pedidos = <(int horarioId, String tema, String dificultad)>[];

  _RepoFalso(this.horarios);

  @override
  Future<List<Horario>> obtenerHorarios() async => horarios;

  @override
  Future<Tutoria> solicitarTutoria({
    required int estudianteId,
    required int horarioId,
    required String tema,
    required String nivelDificultad,
  }) async {
    pedidos.add((horarioId, tema, nivelDificultad));
    final error = errorAlSolicitar;
    if (error != null) {
      errorAlSolicitar = null; // el siguiente intento funciona
      throw error;
    }
    return _creada(horarios.firstWhere((h) => h.id == horarioId, orElse: () => _horario(horarioId, 'Otra')), tema);
  }
}

class _TutoriasFalsas implements TutoriaRepository {
  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) async => [];

  @override
  Future<Tutoria> cancelarTutoria(int tutoriaId) => throw UnimplementedError();
}

void main() {
  group('SolicitarTutoriaViewModel', () {
    test('carga los horarios y saca las materias sin repetir', () async {
      final vm = SolicitarTutoriaViewModel(
          repositorio: _RepoFalso([_horario(1, 'Estadística'), _horario(2, 'Cálculo'), _horario(3, 'Estadística')]),
          estudianteId: 1);
      await vm.cargar();
      expect(vm.estado, EstadoCarga.listo);
      expect(vm.materias, ['Cálculo', 'Estadística']);
    });

    test('filtrar por materia y tocar otra vez el filtro lo quita', () async {
      final vm = SolicitarTutoriaViewModel(
          repositorio: _RepoFalso([_horario(1, 'Estadística'), _horario(2, 'Cálculo')]), estudianteId: 1);
      await vm.cargar();
      vm.elegirMateria('Cálculo');
      expect(vm.horarios.map((h) => h.id), [2]);
      vm.elegirMateria('Cálculo');
      expect(vm.horarios, hasLength(2));
    });

    test('envía el tema sin espacios de sobra y la dificultad', () async {
      final repo = _RepoFalso([_horario(1, 'Estadística')]);
      final vm = SolicitarTutoriaViewModel(repositorio: repo, estudianteId: 1);
      await vm.cargar();
      final t = await vm.solicitar(vm.horarios.first, tema: '  Regresión lineal  ', nivelDificultad: 'Alta');
      expect(t.estado, 'Pendiente');
      expect(repo.pedidos.single, (1, 'Regresión lineal', 'Alta'));
      expect(vm.enviando, isFalse);
    });

    test('si el horario se ocupó, lo quita de la lista y deja pasar las alternativas', () async {
      final libre = _horario(2, 'Estadística', dias: 3);
      final repo = _RepoFalso([_horario(1, 'Estadística'), libre])
        ..errorAlSolicitar = ErrorSolicitud('Alguien más tomó ese horario.',
            alternativas: [libre], horarioOcupado: true);
      final vm = SolicitarTutoriaViewModel(repositorio: repo, estudianteId: 1);
      await vm.cargar();
      await expectLater(
        vm.solicitar(vm.horarios.first, tema: 'Tema', nivelDificultad: 'Media'),
        throwsA(isA<ErrorSolicitud>().having((e) => e.alternativas.single.id, 'alternativa', 2)),
      );
      expect(vm.horarios.map((h) => h.id), [2]);
      expect(vm.enviando, isFalse);
    });
  });

  group('Pantalla «Solicitar tutoría»', () {
    Future<_RepoFalso> abrir(WidgetTester tester, List<Horario> horarios) async {
      final repo = _RepoFalso(horarios);
      await tester.pumpWidget(MaterialApp(
        home: MisTutoriasScreen(estudianteId: 1, servicio: _TutoriasFalsas(), solicitudes: repo),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solicitar tutoría'));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('sin horarios libres muestra el aviso', (tester) async {
      await abrir(tester, []);
      expect(find.text('No hay horarios libres'), findsOneWidget);
    });

    testWidgets('no deja enviar sin tema', (tester) async {
      final repo = await abrir(tester, [_horario(1, 'Estadística')]);
      await tester.tap(find.text('Estadística').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe el tema de la tutoría.'), findsOneWidget);
      expect(repo.pedidos, isEmpty);
    });

    testWidgets('solicitar vuelve a Mis tutorías con la nueva tutoría pendiente', (tester) async {
      final repo = await abrir(tester, [_horario(1, 'Estadística')]);
      await tester.tap(find.text('Estadística').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo-tema')), 'Pruebas de hipótesis');
      await tester.tap(find.text('Alta'));
      await tester.tap(find.text('Enviar solicitud'));
      await tester.pumpAndSettle();

      expect(repo.pedidos.single, (1, 'Pruebas de hipótesis', 'Alta'));
      expect(find.byType(SolicitarTutoriaScreen), findsNothing);
      expect(find.text('Pendiente'), findsOneWidget); // ya está en la lista
      expect(find.textContaining('Solicitud enviada'), findsOneWidget);
    });

    testWidgets('horario ocupado: muestra alternativas y se puede elegir una', (tester) async {
      final libre = _horario(2, 'Estadística', dias: 4);
      final repo = await abrir(tester, [_horario(1, 'Estadística'), libre]);
      repo.errorAlSolicitar = ErrorSolicitud('Alguien más tomó ese horario.',
          alternativas: [libre], horarioOcupado: true);

      await tester.tap(find.text('Estadística').at(1)); // la primera tarjeta (la 0 es el filtro)
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo-tema')), 'Regresión');
      await tester.tap(find.text('Enviar solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('Alguien más tomó ese horario.'), findsOneWidget);

      await tester.tap(find.text('Elegir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar solicitud'));
      await tester.pumpAndSettle();

      expect(repo.pedidos.map((p) => p.$1), [1, 2]); // el segundo intento va al horario libre
      expect(find.byType(SolicitarTutoriaScreen), findsNothing);
    });
  });
}
