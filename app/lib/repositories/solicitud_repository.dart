import '../models/horario.dart';
import '../models/tutoria.dart';

/// Niveles de dificultad que acepta el backend.
const nivelesDificultad = ['Baja', 'Media', 'Alta'];

/// La solicitud no se pudo crear. [mensaje] se muestra tal cual al estudiante.
/// Si el horario se ocupó, [alternativas] trae hasta 3 horarios libres de la
/// misma materia.
class ErrorSolicitud implements Exception {
  final String mensaje;
  final List<Horario> alternativas;

  /// El horario elegido ya no está libre.
  final bool horarioOcupado;

  const ErrorSolicitud(this.mensaje, {this.alternativas = const [], this.horarioOcupado = false});

  @override
  String toString() => mensaje;
}

/// Contrato de datos para solicitar una tutoría (HU-02 y HU-03).
abstract interface class SolicitudRepository {
  /// Horarios futuros y libres, del más cercano al más lejano.
  Future<List<Horario>> obtenerHorarios();

  /// Crea la solicitud; queda **Pendiente**. Lanza [ErrorSolicitud].
  Future<Tutoria> solicitarTutoria({
    required int estudianteId,
    required int horarioId,
    required String tema,
    required String nivelDificultad,
  });
}
