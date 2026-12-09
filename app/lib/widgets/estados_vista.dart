import 'package:flutter/material.dart';

/// Estado 1: mientras se consulta la API. GPE S6: roles + textTheme, scroll.
class EstadoCargando extends StatelessWidget {
  final String mensaje;

  const EstadoCargando({super.key, this.mensaje = 'Cargando tus tutorías…'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(mensaje,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Estado 2: la API falló.
/// Textos del Figma (Estados · «Error de conexión»).
class EstadoError extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;

  const EstadoError({
    super.key,
    this.mensaje = 'Revisa tu conexión e inténtalo de nuevo.',
    required this.onReintentar,
  });

  @override
  Widget build(BuildContext context) {
    return _Centrado(
      icono: Icons.cloud_off,
      // Rol `error`, no color suelto.
      color: Theme.of(context).colorScheme.error,
      titulo: 'No pudimos cargar tus datos',
      detalle: mensaje,
      accion: FilledButton.icon(
        onPressed: onReintentar,
        icon: const Icon(Icons.refresh),
        label: const Text('Reintentar'),
      ),
    );
  }
}

/// Estado 3: la API respondió bien pero sin tutorías (Figma: «Estudiante sin tutorías»).
class EstadoVacio extends StatelessWidget {
  final VoidCallback onRecargar;
  final String titulo;
  final String detalle;

  const EstadoVacio({
    super.key,
    required this.onRecargar,
    this.titulo = 'Aún no tienes tutorías programadas',
    this.detalle = 'Cuando solicites una, verás aquí la fecha y el lugar.',
  });

  @override
  Widget build(BuildContext context) {
    return _Centrado(
      icono: Icons.event_available,
      color: Theme.of(context).colorScheme.primary,
      titulo: titulo,
      detalle: detalle,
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
    final scheme = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return Center(
      // SafeArea lo aplica la pantalla; aquí solo scroll + padding.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 72, color: color),
            const SizedBox(height: 16),
            Text(titulo, textAlign: TextAlign.center, style: texto.titleLarge),
            const SizedBox(height: 8),
            // Texto secundario por rol `onSurfaceVariant`.
            Text(detalle,
                textAlign: TextAlign.center,
                style: texto.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 20),
            accion,
          ],
        ),
      ),
    );
  }
}
