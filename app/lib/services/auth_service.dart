import 'package:dio/dio.dart';

import '../config.dart';
import '../models/usuario.dart';

/// Error de inicio de sesión con un mensaje listo para mostrar al usuario.
class ErrorLogin implements Exception {
  final String mensaje;
  const ErrorLogin(this.mensaje);

  @override
  String toString() => mensaje;
}

class AuthService {
  final Dio _dio;

  AuthService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: apiUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
            ));

  /// POST /auth/login
  Future<Usuario> iniciarSesion(String correo, String clave) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'correo': correo.trim(), 'clave': clave},
      );
      return Usuario.fromJson(r.data!);
    } on DioException catch (e) {
      throw ErrorLogin(_mensaje(e));
    }
  }

  String _mensaje(DioException e) {
    if (e.type == DioExceptionType.badResponse) {
      final detalle = e.response?.data is Map ? e.response?.data['detail'] : null;
      return switch (e.response?.statusCode) {
        400 || 401 when detalle is String => detalle,
        _ => 'No pudimos iniciar sesión. Inténtalo de nuevo.',
      };
    }
    return 'No pudimos conectarnos. Revisa tu conexión e inténtalo de nuevo.';
  }
}
