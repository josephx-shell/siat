// GPE S6 · Contraste medido. Réplica de la fórmula del verificador de WebAIM
// (WCAG 2.x: (L1 + 0.05) / (L2 + 0.05), L = luminancia relativa) sobre los
// roles que usan las pantallas. `Color.computeLuminance()` es la luminancia
// relativa sRGB. Se verifica en los DOS modos, claro y oscuro.
//
//   flutter test test/tema_contraste_test.dart
//
// Los valores medidos se documentan en README (tabla GPE S6 · Contraste).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/tema/tema_app.dart';

/// Razón de contraste WCAG 2.x entre dos colores (1.0 – 21.0).
double contraste(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final claro = math.max(l1, l2);
  final oscuro = math.min(l1, l2);
  return (claro + 0.05) / (oscuro + 0.05);
}

void main() {
  /// Pares que las pantallas usan: (rol texto, rol fondo, nombre).
  List<(Color, Color, String)> pares(ColorScheme s) => [
        (s.onSurface, s.surface, 'texto principal (onSurface / surface)'),
        (s.onSurfaceVariant, s.surface, 'texto secundario (onSurfaceVariant / surface)'),
        (s.onSurface, s.surfaceContainerLowest, 'texto principal en tarjeta (onSurface / surfaceContainerLowest)'),
        (s.onSurfaceVariant, s.surfaceContainer, 'texto secundario en barra/nav (onSurfaceVariant / surfaceContainer)'),
        (s.onSurfaceVariant, s.surfaceContainerLowest, 'texto secundario en campo (onSurfaceVariant / surfaceContainerLowest)'),
        (s.onSurfaceVariant, s.surfaceContainerHighest, 'insignia neutra (onSurfaceVariant / surfaceContainerHighest)'),
        (s.onPrimary, s.primary, 'botón (onPrimary / primary)'),
        (s.onPrimaryContainer, s.primaryContainer, 'insignia (onPrimaryContainer / primaryContainer)'),
        (s.onSecondaryContainer, s.secondaryContainer, 'insignia (onSecondaryContainer / secondaryContainer)'),
        (s.onSecondaryContainer, s.secondaryContainer, 'navegación activa (onSecondaryContainer / secondaryContainer)'),
        (s.onTertiaryContainer, s.tertiaryContainer, 'insignia (onTertiaryContainer / tertiaryContainer)'),
        (s.onError, s.error, 'botón error (onError / error)'),
        (s.onErrorContainer, s.errorContainer, 'mensaje error (onErrorContainer / errorContainer)'),
        (s.error, s.surface, 'texto error (error / surface)'),
        (s.primary, s.surface, 'icono/acento (primary / surface)'),
        (s.inversePrimary, s.inverseSurface, 'snackbar acción (inversePrimary / inverseSurface)'),
        (s.onInverseSurface, s.inverseSurface, 'snackbar texto (onInverseSurface / inverseSurface)'),
      ];

  for (final (nombre, tema) in [('claro', temaClaro), ('oscuro', temaOscuro)]) {
    test('contraste WCAG ≥ 4.5 (AA texto normal) en modo $nombre', () {
      final s = tema.colorScheme;
      // ignore: avoid_print
      print('--- modo $nombre ---');
      for (final (texto, fondo, etiqueta) in pares(s)) {
        final ratio = contraste(texto, fondo);
        // ignore: avoid_print
        print('${ratio.toStringAsFixed(2)}:1  $etiqueta');
        expect(ratio, greaterThanOrEqualTo(4.5),
            reason: 'contraste insuficiente en modo $nombre: $etiqueta');
      }
    });
  }

  test('misma semilla para claro y oscuro; modo sistema centralizado', () {
    // La semilla es el color del cliente (UIDE · marca) en un solo archivo.
    expect(colorSemillaCliente, const Color(0xFF910048));
    expect(temaClaro.colorScheme.brightness, Brightness.light);
    expect(temaOscuro.colorScheme.brightness, Brightness.dark);
  });
}
