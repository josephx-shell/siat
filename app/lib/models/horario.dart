/// Horario de tutoría publicado por un docente (GET /horarios).
class Horario {
  final int id;
  final String docenteNombre;
  final String materia;
  final DateTime inicio;
  final int duracionMin;
  final String modalidad;
  final String franjaHoraria;

  const Horario({
    required this.id,
    required this.docenteNombre,
    required this.materia,
    required this.inicio,
    required this.duracionMin,
    required this.modalidad,
    required this.franjaHoraria,
  });

  factory Horario.fromJson(Map<String, dynamic> json) => Horario(
        id: json['id'] as int,
        docenteNombre: json['docente_nombre'] as String,
        materia: json['materia'] as String,
        inicio: DateTime.parse(json['inicio'] as String),
        duracionMin: json['duracion_min'] as int,
        modalidad: json['modalidad'] as String,
        franjaHoraria: json['franja_horaria'] as String,
      );
}
