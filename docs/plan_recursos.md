# Plan de corrección de recursos (GTA S7)

Revisión de imágenes, fuentes y textos de la app móvil de SIAT-Loja, hecha sobre la rama `solicitar-tutoria`, que es la versión más completa del proyecto.

## Quién revisó qué

| Integrante | Pantallas y recursos |
|---|---|
| Joseph Cartuche | `login_screen`, `mis_tutorias_screen`, `detalle_tutoria_screen`, `solicitar_tutoria_screen`, `widgets/tarjeta_tutoria`, `widgets/estados_vista`, `main.dart`, `assets/iconos/` |
| Angel Medina | `tema/tema_app.dart` (fuente y colores), `en_construccion_screen`, `assets/fonts/`, `pubspec.yaml`, ícono de la app (`ios/` y `android/`) |

## Lista de 12 puntos

| # | Punto | Resultado | Evidencia |
|---|---|---|---|
| 1 | `pubspec.yaml` declara cada carpeta de assets | ✅ Cumple | `assets: - assets/iconos/` y las 4 fuentes de `assets/fonts/`. Son las únicas carpetas. |
| 2 | Rutas de assets en una clase de constantes | ❌ No cumple | `grep -rn "assets/" lib` → 3 rutas en `login_screen.dart:181, 205, 303`. |
| 3 | PNG con variantes 2.0x y 3.0x, o vectores | ✅ Cumple | Los 3 íconos de interfaz son SVG (`correo`, `candado`, `libro`). No hay PNG de interfaz. |
| 4 | Fotos no más grandes de lo necesario | ➖ No aplica | La app no empaqueta fotografías. |
| 5 | Logotipo visible en claro y oscuro | ✅ Cumple | `libro.svg` se pinta con `onPrimary` sobre un círculo `primary` (`login_screen.dart:300-306`). Capturas del iPhone en claro y oscuro: `docs/auditoria-s6/capturas/antes/01` y `02`. |
| 6 | No hay assets declarados sin uso | ❌ No cumple | `Inter-Bold.ttf` (peso 700) está declarado, pero ningún estilo usa 700: `grep -rn "FontWeight" lib` solo encuentra `w600`, y el tema Material 3 usa 400 y 500. Además `cupertino_icons` mete `CupertinoIcons.ttf` (252 KB) y no se usa. |
| 7 | Fuente empaquetada, un archivo por peso | ✅ Cumple | Inter 400, 500, 600 y 700 en `assets/fonts/`, cada una con su `weight:` en `pubspec.yaml`. |
| 8 | La fuente se aplica desde el tema | ✅ Cumple | `fontFamily: _inter` solo en `tema_app.dart:40` y `:60`; ningún `Text` pone su propia fuente. |
| 9 | Textos visibles en un archivo ARB | ❌ No cumple | No existe `lib/l10n/`. Hay **108 textos** escritos en las pantallas (tabla abajo). |
| 10 | Plurales; fechas y montos con formato del idioma | ❌ No cumple | Las fechas se arman a mano con listas de meses en español: `tarjeta_tutoria.dart:12`, `detalle_tutoria_screen.dart:214` y `solicitar_tutoria_screen.dart` (`fechaLarga`). No hay `intl`. |
| 11 | `MaterialApp` con delegados e idiomas, español primero | ❌ No cumple | `main.dart:17-28` no tiene `localizationsDelegates` ni `supportedLocales`, y `flutter_localizations` no está en `pubspec.yaml`. |
| 12 | El ícono no es el de Flutter | ❌ No cumple | `android/.../mipmap-xxxhdpi/ic_launcher.png` tiene el mismo MD5 que la plantilla de Flutter (`57838d52…`). En iOS, `Icon-App-1024x1024@1x.png` es el logo de Flutter. |

### Textos escritos dentro de los widgets (punto 9)

| Archivo | Textos | De ellos, nombres de meses o días |
|---|---|---|
| `login_screen.dart` | 24 | 0 |
| `solicitar_tutoria_screen.dart` | 23 | 19 |
| `detalle_tutoria_screen.dart` | 18 | 12 |
| `tarjeta_tutoria.dart` | 17 | 12 |
| `mis_tutorias_screen.dart` | 12 | 0 |
| `estados_vista.dart` | 7 | 0 |
| `main.dart` | 6 | 0 |
| `en_construccion_screen.dart` | 1 | 0 |
| **Total** | **108** | **43** |

Además hay 16 mensajes de error escritos en `services/` y `view_models/` que también ve el usuario. Hay 2 `tooltip` y ningún `semanticLabel`.

## Hallazgos, ordenados por prioridad

| # | Punto | Prioridad | Causa | Corrección exacta | Responsable | Cuándo |
|---|---|---|---|---|---|---|
| R1 | 11 | **Alta** | La app se hizo solo para español y nunca se activó la localización. | `pubspec.yaml`: agregar `flutter_localizations: {sdk: flutter}`, `intl: any` y `generate: true`. Crear `l10n.yaml` con `arb-dir: lib/l10n` y `template-arb-file: app_es.arb`. En `main.dart`: `localizationsDelegates: AppLocalizations.localizationsDelegates` y `supportedLocales: [Locale('es'), Locale('en')]`. Import: `package:siat_app/l10n/app_localizations.dart`, no `flutter_gen`. | Angel | **GPE S7** |
| R2 | 9 | **Alta** | Los textos se escribieron directo en cada `Text`. Para tener la app en inglés habría que duplicar las pantallas. | Crear `lib/l10n/app_es.arb` y `app_en.arb`, y cambiar cada texto por `AppLocalizations.of(context)!.clave`. Por pantalla: `login_screen` (24) → Joseph; `en_construccion_screen` y `main.dart` (7) → Angel; luego `mis_tutorias`, `detalle`, `solicitar`, `tarjeta` y `estados_vista` → Joseph. | Joseph y Angel | **GPE S7**: Joseph `login_screen`, Angel `en_construccion`. El resto, semana 8. |
| R3 | 10 | Media | Cada pantalla tiene su propia lista de meses en español y arma la hora con `padLeft`. | Usar `DateFormat.MMMMEEEEd(locale).add_Hm()` de `intl` en un solo `lib/formato.dart`, y borrar las 3 listas `_meses`. Para «Ya tienes N solicitudes» del backend, mensaje ARB con `{n, plural, =1{…} other{…}}`. | Joseph | Semana 8 |
| R4 | 12 | Media | El proyecto se creó con `flutter create` y nunca se cambió el ícono. | Agregar `flutter_launcher_icons` en `dev_dependencies`, el ícono en `assets/marca/icono.png` (libro blanco sobre el color de la marca) y correr `dart run flutter_launcher_icons`. | Angel | Semana 8 |
| R5 | 2 | Baja | Las rutas se escribieron en la pantalla de login. | Crear `lib/recursos.dart` con `abstract final class Recursos { static const logo = 'assets/iconos/libro.svg'; … }` y usar `Recursos.logo` en `login_screen.dart`. | Joseph | Semana 8 |
| R6 | 6 | Baja | Se bajaron los 4 pesos de Inter «por si acaso». | Quitar `Inter-Bold.ttf` de `pubspec.yaml` y de `assets/fonts/`, o usarlo si el Figma pide 700. Ahorra 320 KB. | Angel | Semana 8 |
| R7 | 6 | Baja | `flutter create` agrega `cupertino_icons` y nadie lo quitó. | Borrar `cupertino_icons: ^1.0.8` de `dependencies` en `pubspec.yaml`. Ahorra 252 KB. | Angel | Semana 8 |

**Por qué esas prioridades.** R1 y R2 impiden escalar: sin ellas la app no puede existir en otro idioma. R3 y R4 bajan la calidad: fechas que no cambian de idioma y una app que parece una plantilla. R5, R6 y R7 son orden: no rompen nada.

**Hallazgos que no dan error en la consola.** R6 y R7 (fuentes sin usar), R4 (ícono por defecto) y R2 (textos en los widgets) no muestran ningún error ni advertencia: la app compila y corre igual. Se detectan con `grep`, mirando el ícono en el teléfono o cambiando el idioma del teléfono a inglés: la app sigue en español.

## Tamaño de la app

Medido con `flutter build ios --release --analyze-size` (en la Mac del grupo no hay Android SDK para el APK):

| Parte | Tamaño |
|---|---|
| **Runner.app (total)** | **18 MB** (19,0 MB sin redondear) |
| Flutter.framework (motor) | 10 MB |
| App.framework (código Dart + assets) | 8 MB |
| └ código de SIAT (`package:siat_app`) | 82 KB |
| └ `flutter_assets` | **1,6 MB** |
| &nbsp;&nbsp;└ 4 archivos Inter | 1,3 MB (320 KB cada uno) |
| &nbsp;&nbsp;└ `CupertinoIcons.ttf` | 252 KB |
| &nbsp;&nbsp;└ los 3 íconos SVG | menos de 1 KB cada uno |

**Lectura.** Los assets son casi todo fuentes. Dos de ellas no se usan: `Inter-Bold.ttf` (ningún estilo pide 700) y `CupertinoIcons.ttf` (`grep -rn CupertinoIcons lib` no encuentra nada; viene de `cupertino_icons` en `pubspec.yaml`).

**Mejora cuantificada (R6 + R7).** Quitar las dos baja los assets de 1,6 MB a unos **1,0 MB (−572 KB, −36 %)**, sin ningún cambio visible.

## Indicador de escalabilidad (archivos que hay que tocar)

| Cambio | Hoy | Después del plan | Por qué |
|---|---|---|---|
| (a) Logotipo, en la app y en el ícono | **22**: `libro.svg`, `login_screen.dart`, 15 PNG de iOS y 5 de Android hechos a mano | **2**: `assets/marca/logo.svg` y `assets/marca/icono.png`; los íconos se generan con `flutter_launcher_icons` | R4 y R5 |
| (b) Tipografía | **2** de código (`pubspec.yaml`, `tema_app.dart`) más los `.ttf` | **2** (igual) | Ya está centralizada (puntos 7 y 8) |
| (c) Texto del botón «Iniciar sesión» | **2**: `login_screen.dart` y `test/login_screen_test.dart`; en otro idioma, imposible | **1** por idioma: `app_es.arb` (y `app_en.arb`) | R1 y R2 |
