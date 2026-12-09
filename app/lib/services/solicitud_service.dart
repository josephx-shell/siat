import 'package:dio/dio.dart';

import '../config.dart';
import '../models/horario.dart';
import '../models/tutoria.dart';
import '../repositories/solicitud_repository.dart';

/// Implementación HTTP (Dio) de [SolicitudRepository].
class SolicitudService implements SolicitudRepository {
  final Dio _dio;

  SolicitudService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: apiUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
            ));

  /// GET /horarios → horarios futuros y libres.
  @override
  Future<List<Horario>> obtenerHorarios() async {
    try {
      final respuesta = await _dio.get<List<dynamic>>('/horarios');
      return (respuesta.data ?? [])
          .map((e) => Horario.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ErrorSolicitud(_mensajeRed(e));
    }
  }

  /// POST /tutorias → la tutoría creada (Pendiente).
  @override
  Future<Tutoria> solicitarTutoria({
    required int estudianteId,
    required int horarioId,
    required String tema,
    required String nivelDificultad,
  }) async {
    try {
      final respuesta = await _dio.post<Map<String, dynamic>>('/tutorias', data: {
        'estudiante_id': estudianteId,
        'horario_id': horarioId,
        'tema': tema,
        'nivel_dificultad': nivelDificultad,
      });
      return Tutoria.fromJson(respuesta.data!);
    } on DioException catch (e) {
      throw _errorDeSolicitud(e);
    }
  }

  ErrorSolicitud _errorDeSolicitud(DioException e) {
    final datos = e.response?.data;
    switch (e.response?.statusCode) {
      case 409 when datos is Map:
        final alternativas = (datos['alternativas'] as List? ?? [])
            .map((h) => Horario.fromJson(h as Map<String, dynamic>))
            .toList();
        return ErrorSolicitud('Alguien más tomó ese horario.',
            alternativas: alternativas, horarioOcupado: true);
      // 400: reglas del negocio (anticipación, máximo de pendientes). El
      // backend ya manda el mensaje en español.
      case 400 when datos is Map && datos['detail'] is String:
        return ErrorSolicitud(datos['detail'] as String);
      case 422:
        return const ErrorSolicitud('Revisa el tema: no puede estar vacío ni pasar de 300 caracteres.');
      default:
        return ErrorSolicitud(_mensajeRed(e));
    }
  }

  String _mensajeRed(DioException e) => switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout =>
          'El servidor tardó demasiado en responder.',
        DioExceptionType.connectionError => 'No hay conexión con el servidor.',
        DioExceptionType.badResponse => 'El servidor respondió con error ${e.response?.statusCode}.',
        _ => 'Ocurrió un error inesperado.',
      };
}
