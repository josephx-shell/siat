import 'package:flutter/material.dart';

/// Variables «SIAT · Color» del Figma (SIAT-Loja · Prototipo móvil).
abstract final class SiatColores {
  static const primario = Color(0xFF910048); // marca/primario
  static const sobrePrimario = Colors.white; // texto/sobre-primario
  static const textoPrincipal = Color(0xFF1A1D23); // texto/principal
  static const textoSecundario = Color(0xFF4A5160); // texto/secundario
  static const borde = Color(0xFFDDE1E7); // borde/default
  static const tarjeta = Colors.white; // superficie/tarjeta

  // Pendiente de confirmar con las capturas de E2–E9 (no se pudieron leer de Figma)
  static const fondo = Color(0xFFF6F7F9);
  static const error = Color(0xFFB42318);
}

/// Variables «SIAT · Espaciado» del Figma.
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

const _inter = 'Inter';

/// Estilos de texto del Figma (todos en Inter).
abstract final class SiatTexto {
  static TextStyle get tituloXL => TextStyle(
      fontFamily: _inter, fontSize: 28, fontWeight: FontWeight.w700, height: 36 / 28, color: SiatColores.textoPrincipal);
  static TextStyle get cuerpoL => TextStyle(
      fontFamily: _inter, fontSize: 16, fontWeight: FontWeight.w400, height: 24 / 16, color: SiatColores.textoPrincipal);
  static TextStyle get cuerpoM => TextStyle(
      fontFamily: _inter, fontSize: 14, fontWeight: FontWeight.w400, height: 20 / 14, color: SiatColores.textoSecundario);
  static TextStyle get etiquetaL => TextStyle(
      fontFamily: _inter, fontSize: 16, fontWeight: FontWeight.w600, height: 20 / 16);
  static TextStyle get etiquetaM => TextStyle(
      fontFamily: _inter, fontSize: 14, fontWeight: FontWeight.w600, height: 18 / 14, color: SiatColores.textoPrincipal);
  static TextStyle get leyenda => TextStyle(
      fontFamily: _inter, fontSize: 12, fontWeight: FontWeight.w500, height: 16 / 12, color: SiatColores.textoSecundario);
}

ThemeData temaSiat() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: _inter,
    colorScheme: ColorScheme.fromSeed(
      seedColor: SiatColores.primario,
      primary: SiatColores.primario,
      onPrimary: SiatColores.sobrePrimario,
      surface: SiatColores.tarjeta,
      onSurface: SiatColores.textoPrincipal,
      error: SiatColores.error,
    ),
    scaffoldBackgroundColor: SiatColores.fondo,
  );

  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(SiatRadio.md));
  const tamanoBoton = Size(48, 48); // áreas táctiles de 44 px o más
  const relleno = EdgeInsets.symmetric(horizontal: SiatEspacio.s24, vertical: SiatEspacio.s12);

  OutlineInputBorder bordeCampo(Color color, [double ancho = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(SiatRadio.md),
        borderSide: BorderSide(color: color, width: ancho),
      );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: _inter,
      bodyColor: SiatColores.textoPrincipal,
      displayColor: SiatColores.textoPrincipal,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: SiatColores.primario,
        foregroundColor: SiatColores.sobrePrimario,
        minimumSize: tamanoBoton,
        padding: relleno,
        shape: forma,
        textStyle: SiatTexto.etiquetaL,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SiatColores.primario,
        backgroundColor: SiatColores.tarjeta,
        minimumSize: tamanoBoton,
        padding: relleno,
        shape: forma,
        side: const BorderSide(color: SiatColores.primario, width: 1.5),
        textStyle: SiatTexto.etiquetaL,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: SiatColores.primario,
        minimumSize: tamanoBoton,
        padding: const EdgeInsets.symmetric(horizontal: SiatEspacio.s8, vertical: SiatEspacio.s12),
        shape: forma,
        textStyle: SiatTexto.etiquetaL,
      ),
    ),
    cardTheme: CardThemeData(
      color: SiatColores.tarjeta,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SiatRadio.md),
        side: const BorderSide(color: SiatColores.borde),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: SiatColores.tarjeta,
      foregroundColor: SiatColores.textoPrincipal,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SiatColores.tarjeta,
      hintStyle: SiatTexto.cuerpoL.copyWith(color: SiatColores.textoSecundario),
      contentPadding: const EdgeInsets.symmetric(
          horizontal: SiatEspacio.s16, vertical: SiatEspacio.s12),
      border: bordeCampo(SiatColores.borde),
      enabledBorder: bordeCampo(SiatColores.borde),
      focusedBorder: bordeCampo(SiatColores.primario, 1.5),
      errorBorder: bordeCampo(SiatColores.error),
      focusedErrorBorder: bordeCampo(SiatColores.error, 1.5),
    ),
  );
}
