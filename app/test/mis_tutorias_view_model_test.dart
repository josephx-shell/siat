import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/tutoria.dart';
import 'package:siat_app/repositories/tutoria_repository.dart';
import 'package:siat_app/view_models/mis_tutorias_view_model.dart';

/// GTA S6 · eje 6: prueba del view model con un repositorio falso, sin red.
class _RepositorioFalso implements TutoriaRepository {
  Completer<List<Tutoria>> respuesta = Completer();
  int llamadas = 0;

  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) {
    llamadas++;
    return respuesta.future;
  }

  @override
  Future<Tutoria> cancelarTutoria(int tutoriaId) => throw UnimplementedError();
}

Tutoria _tutoria(int id, {String estado = 'Pendiente'}) => Tutoria(
      id: id,
      estado: estado,
      tema: 'Tema $id',
      nivelDificultad: 'Media',
      materia: 'Materia $id',
      inicio: DateTime(2026, 12, 10, 9),
      duracionMin: 60,
      modalidad: 'Presencial',
      franjaHoraria: 'Mañana',
      docenteNombre: 'Ing. Andrea Paredes',
    );

void main() {
  late _RepositorioFalso repo;
  late MisTutoriasViewModel vm;
  late int avisos;

  setUp(() {
    repo = _RepositorioFalso();
    vm = MisTutoriasViewModel(repositorio: repo, estudianteId: 1);
    avisos = 0;
    vm.addListener(() => avisos++);
  });

  test('cargar: pasa de cargando a listo y avisa a la vista', () async {
    final carga = vm.cargar();
    expect(vm.estado, EstadoCarga.cargando);

    repo.respuesta.complete([_tutoria(1), _tutoria(2)]);
    await carga;

    expect(vm.estado, EstadoCarga.listo);
    expect(vm.tutorias.map((t) => t.id), [1, 2]);
    expect(avisos, 2); // al empezar y al terminar
  });

  test('cargar: si el repositorio falla, el estado es error', () async {
    final carga = vm.cargar();
    repo.respuesta.completeError(Exception('sin red'));
    await carga;

    expect(vm.estado, EstadoCarga.error);
    expect(vm.tutorias, isEmpty);
  });

  test('reintentar después de un error vuelve a pedir la lista', () async {
    final primera = vm.cargar();
    repo.respuesta.completeError(Exception('sin red'));
    await primera;

    repo.respuesta = Completer()..complete([_tutoria(1)]);
    await vm.cargar();

    expect(repo.llamadas, 2);
    expect(vm.estado, EstadoCarga.listo);
  });

  test('reemplazar: la tutoría cancelada llega a la lista', () async {
    repo.respuesta.complete([_tutoria(1), _tutoria(2)]);
    await vm.cargar();
    avisos = 0;

    vm.reemplazar(_tutoria(2, estado: 'Cancelada'));

    expect(vm.tutorias[1].estado, 'Cancelada');
    expect(vm.tutorias[0].estado, 'Pendiente');
    expect(avisos, 1);
  });

  test('reemplazar un id que no está no cambia nada ni avisa', () async {
    repo.respuesta.complete([_tutoria(1)]);
    await vm.cargar();
    avisos = 0;

    vm.reemplazar(_tutoria(99, estado: 'Cancelada'));

    expect(vm.tutorias.single.estado, 'Pendiente');
    expect(avisos, 0);
  });

  test('la respuesta que llega tras cerrar la pantalla no da error', () async {
    final carga = vm.cargar();
    vm.dispose(); // el usuario salió antes de que respondiera la API
    repo.respuesta.complete([_tutoria(1)]);
    await expectLater(carga, completes);
  });
}
