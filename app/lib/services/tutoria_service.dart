import 'package:dio/dio.dart';

import '../config.dart';
import '../models/tutoria.dart';

class TutoriaService {
  final Dio _dio;

  TutoriaService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: apiUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
            ));

  /// GET /tutorias → tutorías del estudiante con su riesgo de inasistencia.
  Future<List<Tutoria>> obtenerTutorias({String estudianteId = 'EST-001'}) async {
    try {
      final respuesta = await _dio.get<List<dynamic>>(
        '/tutorias',
        queryParameters: {
          'estudiante_id': estudianteId,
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
