/// Tutoría tal como la ve el estudiante (GET /estudiantes/{id}/tutorias).
///
/// El riesgo de inasistencia NO llega a la app del estudiante: solo lo ve el
/// docente en la web, para no etiquetar al estudiante (LOPDP).
class Tutoria {
  final int id;
  final String estado;
  final String tema;
  final String nivelDificultad;
  final String materia;
  final DateTime inicio;
  final int duracionMin;
  final String modalidad;
  final String franjaHoraria;
  final String docenteNombre;
  final bool? asistio;

  const Tutoria({
    required this.id,
    required this.estado,
    required this.tema,
    required this.nivelDificultad,
    required this.materia,
    required this.inicio,
    required this.duracionMin,
    required this.modalidad,
    required this.franjaHoraria,
    required this.docenteNombre,
    this.asistio,
  });

  factory Tutoria.fromJson(Map<String, dynamic> json) => Tutoria(
        id: json['id'] as int,
        estado: json['estado'] as String,
        tema: json['tema'] as String,
        nivelDificultad: json['nivel_dificultad'] as String,
        materia: json['materia'] as String,
        inicio: DateTime.parse(json['inicio'] as String),
        duracionMin: json['duracion_min'] as int,
        modalidad: json['modalidad'] as String,
        franjaHoraria: json['franja_horaria'] as String,
        docenteNombre: json['docente_nombre'] as String,
        asistio: json['asistio'] as bool?,
      );

  bool get esFutura => inicio.isAfter(DateTime.now());

  /// Misma regla que el backend: activa (Pendiente, Aceptada o Reprogramada) y futura.
  bool get sePuedeCancelar =>
      const ['Pendiente', 'Aceptada', 'Reprogramada'].contains(estado) && esFutura;
}
