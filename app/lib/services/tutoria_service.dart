import 'package:dio/dio.dart';

import '../config.dart';
import '../models/tutoria.dart';
import '../repositories/tutoria_repository.dart';

/// Implementación HTTP (Dio) de [TutoriaRepository].
class TutoriaService implements TutoriaRepository {
  final Dio _dio;

  TutoriaService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: apiUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
            ));

  /// GET /estudiantes/{id}/tutorias → tutorías del estudiante, de la más reciente a la más antigua.
  @override
  Future<List<Tutoria>> obtenerTutorias({required int estudianteId}) async {
    try {
      final respuesta = await _dio.get<List<dynamic>>(
        '/estudiantes/$estudianteId/tutorias',
        queryParameters: {
          if (escenarioDemo.isNotEmpty) 'escenario': escenarioDemo,
        },
      );
      final datos = respuesta.data ?? [];
      return datos
          .map((e) => Tutoria.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_mensaje(e));
    }
  }

  /// PATCH /tutorias/{id}/cancelar → la tutoría ya cancelada.
  @override
  Future<Tutoria> cancelarTutoria(int tutoriaId) async {
    try {
      final respuesta =
          await _dio.patch<Map<String, dynamic>>('/tutorias/$tutoriaId/cancelar');
      return Tutoria.fromJson(respuesta.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw Exception('Esta tutoría ya no se puede cancelar.');
      }
      throw Exception(_mensaje(e));
    }
  }

  String _mensaje(DioException e) => switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout =>
          'El servidor tardó demasiado en responder.',
        DioExceptionType.connectionError =>
          'No hay conexión con el servidor ($apiUrl).',
        DioExceptionType.badResponse =>
          'El servidor respondió con error ${e.response?.statusCode}.',
        _ => 'Ocurrió un error inesperado.',
      };
}
