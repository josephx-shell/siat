enum Rol { estudiante, docente }

class Usuario {
  final int id;
  final Rol rol;
  final String nombre;
  final String correo;
  final String? carrera;
  final int? semestre;

  const Usuario({
    required this.id,
    required this.rol,
    required this.nombre,
    required this.correo,
    this.carrera,
    this.semestre,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
        id: json['id'] as int,
        rol: json['rol'] == 'docente' ? Rol.docente : Rol.estudiante,
        nombre: json['nombre'] as String,
        correo: json['correo'] as String,
        carrera: json['carrera'] as String?,
        semestre: json['semestre'] as int?,
      );
}
