import 'package:flutter/foundation.dart';

import '../models/tutoria.dart';
import '../repositories/tutoria_repository.dart';

/// Estado de la carga de «Mis tutorías».
enum EstadoCarga { cargando, error, listo }

/// View model de «Mis tutorías» (GTA S6 · ejes 3 y 5).
///
/// Es el dueño de la lista. Recibe el repositorio por el constructor, así que
/// se prueba sin red. La pantalla lo escucha con `context.watch` y llama a sus
/// métodos con `context.read`; no guarda datos ni llama al backend.
class MisTutoriasViewModel extends ChangeNotifier {
  final TutoriaRepository repositorio;
  final int estudianteId;

  MisTutoriasViewModel({required this.repositorio, required this.estudianteId});

  EstadoCarga _estado = EstadoCarga.cargando;
  List<Tutoria> _tutorias = const [];
  bool _eliminado = false;

  EstadoCarga get estado => _estado;
  List<Tutoria> get tutorias => List.unmodifiable(_tutorias);

  /// Pide la lista al repositorio. Si falla, el estado queda en `error`.
  Future<void> cargar() async {
    _estado = EstadoCarga.cargando;
    _avisar();
    try {
      _tutorias = await repositorio.obtenerTutorias(estudianteId: estudianteId);
      _estado = EstadoCarga.listo;
    } catch (_) {
      _estado = EstadoCarga.error;
    }
    _avisar();
  }

  /// Reemplaza una tutoría que cambió en el detalle (por ejemplo, cancelada).
  void reemplazar(Tutoria cambiada) {
    final i = _tutorias.indexWhere((t) => t.id == cambiada.id);
    if (i == -1) return;
    _tutorias = [..._tutorias]..[i] = cambiada;
    _avisar();
  }

  /// Agrega arriba la tutoría que el estudiante acaba de solicitar.
  void agregar(Tutoria nueva) {
    _tutorias = [nueva, ..._tutorias];
    _estado = EstadoCarga.listo;
    _avisar();
  }

  /// La respuesta puede llegar después de cerrar la pantalla.
  void _avisar() {
    if (!_eliminado) notifyListeners();
  }

  @override
  void dispose() {
    _eliminado = true;
    super.dispose();
  }
}
