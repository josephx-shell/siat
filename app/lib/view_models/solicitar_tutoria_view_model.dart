import 'package:flutter/foundation.dart';

import '../models/horario.dart';
import '../models/tutoria.dart';
import '../repositories/solicitud_repository.dart';
import 'mis_tutorias_view_model.dart' show EstadoCarga;

/// View model de «Solicitar una tutoría» (HU-02 + HU-03).
///
/// Carga los horarios libres, filtra por materia y envía la solicitud. Recibe
/// el repositorio por el constructor, así que se prueba sin red.
class SolicitarTutoriaViewModel extends ChangeNotifier {
  final SolicitudRepository repositorio;
  final int estudianteId;

  SolicitarTutoriaViewModel({required this.repositorio, required this.estudianteId});

  EstadoCarga _estado = EstadoCarga.cargando;
  List<Horario> _horarios = const [];
  String? _materia;
  bool _enviando = false;
  bool _eliminado = false;

  EstadoCarga get estado => _estado;
  bool get enviando => _enviando;

  /// Materia elegida en los filtros; `null` = todas.
  String? get materia => _materia;

  /// Materias que tienen al menos un horario, en orden alfabético.
  List<String> get materias => {for (final h in _horarios) h.materia}.toList()..sort();

  /// Horarios que se muestran según el filtro.
  List<Horario> get horarios => _materia == null
      ? List.unmodifiable(_horarios)
      : _horarios.where((h) => h.materia == _materia).toList();

  Future<void> cargar() async {
    _estado = EstadoCarga.cargando;
    _avisar();
    try {
      _horarios = await repositorio.obtenerHorarios();
      _estado = EstadoCarga.listo;
    } catch (_) {
      _estado = EstadoCarga.error;
    }
    _avisar();
  }

  /// Toca el mismo filtro otra vez para quitarlo.
  void elegirMateria(String? materia) {
    _materia = materia == _materia ? null : materia;
    _avisar();
  }

  /// Envía la solicitud. Devuelve la tutoría creada; si falla lanza
  /// [ErrorSolicitud] para que la vista muestre el mensaje y las alternativas.
  Future<Tutoria> solicitar(Horario horario, {required String tema, required String nivelDificultad}) async {
    if (_enviando) throw const ErrorSolicitud('Ya se está enviando la solicitud.');
    _enviando = true;
    _avisar();
    try {
      return await repositorio.solicitarTutoria(
        estudianteId: estudianteId,
        horarioId: horario.id,
        tema: tema.trim(),
        nivelDificultad: nivelDificultad,
      );
    } on ErrorSolicitud catch (e) {
      // El horario ya no está libre: se quita de la lista.
      if (e.horarioOcupado) {
        _horarios = _horarios.where((h) => h.id != horario.id).toList();
      }
      rethrow;
    } catch (_) {
      throw const ErrorSolicitud('Ocurrió un error inesperado.');
    } finally {
      _enviando = false;
      _avisar();
    }
  }

  void _avisar() {
    if (!_eliminado) notifyListeners();
  }

  @override
  void dispose() {
    _eliminado = true;
    super.dispose();
  }
}
