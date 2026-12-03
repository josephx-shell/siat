import '../models/tutoria.dart';

/// Contrato de datos de tutorías (GTA S6 · eje 3).
///
/// Las pantallas y los view models dependen de esta interfaz, no de Dio ni
/// de la URL del backend. `TutoriaService` es la implementación HTTP; en las
/// pruebas se usa un repositorio falso.
abstract interface class TutoriaRepository {
  /// Tutorías del estudiante, de la más reciente a la más antigua.
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId});

  /// Cancela la tutoría y devuelve su versión actualizada.
  Future<Tutoria> cancelarTutoria(int tutoriaId);
}
