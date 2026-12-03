import 'package:flutter/material.dart';

/// GPE S6 · Tema del proyecto — ÚNICO archivo de tema del grupo.
///
/// [colorSemillaCliente] es el color institucional del cliente (UIDE · marca
/// · Figma «SIAT · Color», `marca/primario` #910048) y se usa como `seedColor`.
/// [ColorScheme.fromSeed] deriva de esa semilla TODOS los roles del esquema
/// (`surface`, `onSurface`, `onSurfaceVariant`, `primaryContainer`,
/// `errorContainer`, `outline`, ...) y genera versiones clara y oscura con el
/// mismo criterio. No hay colores sueltos en pantallas: cada widget pide un
/// rol con `Theme.of(context).colorScheme...` y los textos usan
/// `Theme.of(context).textTheme...`. Si el cliente cambia su color de marca,
/// se cambia aquí una sola vez.
const Color colorSemillaCliente = Color(0xFF910048);

/// Tema claro. Construido con la misma función que [temaOscuro].
final ThemeData temaClaro = construirTema(Brightness.light);

/// Tema oscuro. Construido con la misma función que [temaClaro].
final ThemeData temaOscuro = construirTema(Brightness.dark);

/// Política de modo (GPE S6): `ThemeMode.system` en `main.dart`.
/// La app sigue el ajuste del sistema operativo; el usuario puede cambiarlo
/// desde la cortina de ajustes rápidos sin reiniciar. Como el modo claro y
/// el oscuro salen de la misma semilla y ningún color está escrito a mano,
/// el cambio no pierde contenido ni reconstruye el `State` de las pantallas:
/// no hay claves nuevas ni navegación, solo se re-pinta con otros roles.
///
/// Función única que construye ambos temas: solo cambia `brightness`.
ThemeData construirTema(Brightness brightness) {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: colorSemillaCliente,
    brightness: brightness,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    fontFamily: _inter,
    // Texto: estilos de `textTheme`, colores por rol del esquema.
    scaffoldBackgroundColor: colorScheme.surface,
  );

  final forma = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(SiatRadio.md),
  );
  const tamanoBoton = Size(48, 48); // áreas táctiles de 44 px o más
  const relleno =
      EdgeInsets.symmetric(horizontal: SiatEspacio.s24, vertical: SiatEspacio.s12);

  OutlineInputBorder bordeCampo(Color color, [double ancho = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(SiatRadio.md),
        borderSide: BorderSide(color: color, width: ancho),
      );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: _inter,
      // Texto principal / secundario por rol; contraste medido en el README.
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    ),
    // Temas de componentes centralizados (roles, no colores sueltos).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        disabledBackgroundColor: colorScheme.onSurface.withValues(alpha: 0.12),
        disabledForegroundColor: colorScheme.onSurface.withValues(alpha: 0.38),
        minimumSize: tamanoBoton,
        padding: relleno,
        shape: forma,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.primary,
        backgroundColor: const Color(0x00000000),
        minimumSize: tamanoBoton,
        padding: relleno,
        shape: forma,
        side: BorderSide(color: colorScheme.outline, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colorScheme.primary,
        minimumSize: tamanoBoton,
        padding: const EdgeInsets.symmetric(
            horizontal: SiatEspacio.s8, vertical: SiatEspacio.s12),
        shape: forma,
      ),
    ),
    cardTheme: CardThemeData(
      color: colorScheme.surfaceContainerLowest,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SiatRadio.md),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerLowest,
      hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
      contentPadding: const EdgeInsets.symmetric(
          horizontal: SiatEspacio.s16, vertical: SiatEspacio.s12),
      border: bordeCampo(colorScheme.outline),
      enabledBorder: bordeCampo(colorScheme.outline),
      focusedBorder: bordeCampo(colorScheme.primary, 1.5),
      errorBorder: bordeCampo(colorScheme.error),
      focusedErrorBorder: bordeCampo(colorScheme.error, 1.5),
    ),
    // Navegación adaptable (GPE S6): mismos roles en barra y riel.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colorScheme.surfaceContainer,
      indicatorColor: colorScheme.secondaryContainer,
      elevation: 0,
      height: 64,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: colorScheme.surfaceContainer,
      indicatorColor: colorScheme.secondaryContainer,
      useIndicator: true,
    ),
    dividerTheme: DividerThemeData(color: colorScheme.outlineVariant, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colorScheme.inverseSurface,
      contentTextStyle: TextStyle(color: colorScheme.onInverseSurface),
      actionTextColor: colorScheme.inversePrimary,
    ),
  );
}

const _inter = 'Inter';

/// Variables «SIAT · Espaciado» del Figma (no son colores).
abstract final class SiatEspacio {
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
  static const s24 = 24.0;
}

abstract final class SiatRadio {
  static const md = 12.0;
  static const completo = 999.0;
}
