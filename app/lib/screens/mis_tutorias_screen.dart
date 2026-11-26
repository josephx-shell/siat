import 'package:flutter/material.dart';

import '../models/tutoria.dart';
import '../services/tutoria_service.dart';
import '../widgets/estados_vista.dart';
import '../widgets/tarjeta_tutoria.dart';

/// Pantalla "Mis tutorías": lista las tutorías del estudiante con el
/// riesgo de inasistencia que calcula el modelo de IA del backend.
class MisTutoriasScreen extends StatefulWidget {
  final TutoriaService? servicio;

  const MisTutoriasScreen({super.key, this.servicio});

  @override
  State<MisTutoriasScreen> createState() => _MisTutoriasScreenState();
}

class _MisTutoriasScreenState extends State<MisTutoriasScreen> {
  late final TutoriaService _servicio = widget.servicio ?? TutoriaService();
  late Future<List<Tutoria>> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _servicio.obtenerTutorias();
  }

  void _recargar() => setState(() => _futuro = _servicio.obtenerTutorias());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis tutorías')),
      body: FutureBuilder<List<Tutoria>>(
        future: _futuro,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const EstadoCargando();
          }
          if (snapshot.hasError) {
            return EstadoError(
              mensaje: snapshot.error.toString().replaceFirst('Exception: ', ''),
              onReintentar: _recargar,
            );
          }
          final tutorias = snapshot.data ?? [];
          if (tutorias.isEmpty) {
            return EstadoVacio(onRecargar: _recargar);
          }
          return RefreshIndicator(
            onRefresh: () async => _recargar(),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: tutorias.length,
              itemBuilder: (_, i) => TarjetaTutoria(tutoria: tutorias[i]),
            ),
          );
        },
      ),
    );
  }
}
