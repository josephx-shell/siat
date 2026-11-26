enum NivelRiesgo { bajo, medio, alto, desconocido }

class Tutoria {
  final String id;
  final DateTime fecha;
  final String carrera;
  final String materia;
  final String? modalidad;
  final String? franjaHoraria;
  final double? duracionMin;
  final String estado;
  final double? riesgoInasistencia;

  const Tutoria({
    required this.id,
    required this.fecha,
    required this.carrera,
    required this.materia,
    required this.estado,
    this.modalidad,
    this.franjaHoraria,
    this.duracionMin,
    this.riesgoInasistencia,
  });

  factory Tutoria.fromJson(Map<String, dynamic> json) => Tutoria(
        id: json['id_tutoria'] as String,
        fecha: DateTime.parse(json['fecha_tutoria'] as String),
        carrera: json['carrera'] as String,
        materia: json['materia'] as String,
        modalidad: json['modalidad'] as String?,
        franjaHoraria: json['franja_horaria'] as String?,
        duracionMin: (json['duracion_min'] as num?)?.toDouble(),
        estado: json['estado_solicitud'] as String,
        riesgoInasistencia: (json['riesgo_inasistencia'] as num?)?.toDouble(),
      );

  /// Mismos cortes que el backend (app/main.py → nivel_de_riesgo).
  NivelRiesgo get nivelRiesgo => switch (riesgoInasistencia) {
        null => NivelRiesgo.desconocido,
        >= 0.6 => NivelRiesgo.alto,
        >= 0.4 => NivelRiesgo.medio,
        _ => NivelRiesgo.bajo,
      };
}
