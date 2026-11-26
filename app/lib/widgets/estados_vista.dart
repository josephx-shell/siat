import 'package:flutter/material.dart';

/// Estado 1: mientras se consulta la API.
class EstadoCargando extends StatelessWidget {
  const EstadoCargando({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Cargando tus tutorías…', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

/// Estado 2: la API falló.
class EstadoError extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;

  const EstadoError({super.key, required this.mensaje, required this.onReintentar});

  @override
  Widget build(BuildContext context) {
    return _Centrado(
      icono: Icons.cloud_off,
      color: Colors.redAccent,
      titulo: 'No pudimos cargar tus tutorías',
      detalle: mensaje,
      accion: FilledButton.icon(
        onPressed: onReintentar,
        icon: const Icon(Icons.refresh),
        label: const Text('Reintentar'),
      ),
    );
  }
}

/// Estado 3: la API respondió bien pero sin tutorías.
class EstadoVacio extends StatelessWidget {
  final VoidCallback onRecargar;

  const EstadoVacio({super.key, required this.onRecargar});

  @override
  Widget build(BuildContext context) {
    return _Centrado(
      icono: Icons.event_available,
      color: Colors.teal,
      titulo: 'Aún no tienes tutorías',
      detalle: 'Cuando solicites una tutoría aparecerá aquí con su estado.',
      accion: OutlinedButton(onPressed: onRecargar, child: const Text('Actualizar')),
    );
  }
}

class _Centrado extends StatelessWidget {
  final IconData icono;
  final Color color;
  final String titulo;
  final String detalle;
  final Widget accion;

  const _Centrado({
    required this.icono,
    required this.color,
    required this.titulo,
    required this.detalle,
    required this.accion,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 72, color: color),
            const SizedBox(height: 16),
            Text(titulo,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(detalle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),
            accion,
          ],
        ),
      ),
    );
  }
}
