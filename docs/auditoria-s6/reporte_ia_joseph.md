# Paso 2 · Reporte del auditor IA (solo lectura)

- **IA y modelo:** Claude Opus 5.5 (Anthropic), dentro de Claude Code, usado solo para leer.
- **Quién lo corrió:** Joseph Cartuche.
- **Sobre qué:** rama `auditoria-s6`, commit `2a57b34`, que incluye la rama de Angel.
- **Prompt:** el de la GTA S6, copiado tal cual. Archivos prioritarios: `lib/main.dart`, `lib/sesion.dart`, `lib/config.dart`, `lib/models/*`, `lib/services/*`, `lib/screens/login_screen.dart`, `lib/screens/mis_tutorias_screen.dart`, `lib/screens/detalle_tutoria_screen.dart`, `lib/widgets/*`.
- **Archivos no prioritarios** (de Angel): `lib/tema/tema_app.dart`, `lib/screens/en_construccion_screen.dart` y `test/*`. Se revisaron por encima.
- **Lo que la IA declara que NO revisó a fondo:** `android/` e `ios/`, salvo `Info.plist`, y `test_capturas/s6_capturas_test.dart`.

> Este archivo guarda la salida de la IA **antes** de verificarla.
> La clasificación final (confirmado, falso positivo o preferencia) está en `hallazgos.md` y no siempre coincide con lo que dice aquí.

## 1) Tabla de hallazgos de la IA

| # | Eje | Severidad (IA) | Archivo y línea | Qué está mal y por qué | Cómo corregirlo | Confianza | Qué comprobar |
|---|---|---|---|---|---|---|---|
| IA-1 | 7 Datos sensibles | **Alta** | `lib/screens/login_screen.dart:11-12, 235-238` | `_correoDemoTutor` y `_claveDemo = 'siat2026'` están escritos en el código. El botón «Soy tutor» inicia sesión con ellos. Todo lo que va en la app se puede extraer del binario, y esa contraseña sirve en el backend. | Quitar las constantes. Leer las credenciales de demo con `String.fromEnvironment` y mostrar el botón solo si se definieron al compilar. | Alta | Hacer `strings` sobre el binario de release y buscar `siat2026`. |
| IA-2 | 4 Navegación | **Alta** | `lib/main.dart:73-82`; `login_screen.dart:241-243` | El botón «Administración» abre la pantalla de administración **sin iniciar sesión**. Es una pantalla privada accesible. | Poner un `redirect` en go_router que mande a `/login` si no hay sesión o si el rol no es administrador. | Media | Abrir la app, tocar «Administración» y ver qué datos muestra. |
| IA-3 | 4 Navegación | Media | `lib/main.dart:37-49`; `mis_tutorias_screen.dart:75-77` | Se navega con `Navigator.push`, `pushReplacement` y `MaterialPageRoute`. No hay `router.dart`, `redirect`, `refreshListenable` ni `errorBuilder`. | Agregar go_router con un único `router.dart` y rutas en constantes. Usar `go` al entrar y salir de la sesión, y `push` para el detalle. | Alta | El grep del eje 4 devuelve 12 líneas. |
| IA-4 | 5 Estado | Media | `lib/sesion.dart:7-16`; `login_screen.dart:98`; `main.dart:44` | La sesión es una **variable global** (`Sesion.actual`) que se modifica sin `notifyListeners()`. Nadie se entera cuando cambia, y un router no puede escuchar sus cambios. | Convertirla en un `SesionViewModel extends ChangeNotifier` entregado con Provider, y pasarlo como `refreshListenable` del router. | Alta | El grep del eje 5 sale vacío porque no se usa Provider. |
| IA-5 | 3 Arquitectura | Media | `mis_tutorias_screen.dart:29, 63-66, 88-93`; `detalle_tutoria_screen.dart:23, 58-72`; `login_screen.dart:36, 96-98` | Las pantallas **crean el servicio HTTP** (`widget.servicio ?? TutoriaService()`) y tienen lógica: cargar, reemplazar la tutoría en la lista y cancelar. La vista conoce la capa de datos. | Crear un `TutoriaRepository` y un view model (`ChangeNotifier`) que lo reciba por el constructor. La pantalla solo dibuja y llama métodos del view model. | Alta | Leer los `import` de cada pantalla: importan `services/`. |
| IA-6 | 6 Pruebas | Media | `test/*` | No existe ninguna prueba de un **view model con un repositorio falso**. Las pruebas son de widgets y sus servicios falsos heredan de la clase concreta `TutoriaService`, que crea un `Dio` real. | Después de IA-5, escribir `test/mis_tutorias_view_model_test.dart` con un `RepositorioFalso implements TutoriaRepository`. | Alta | `grep -r ViewModel test/` sale vacío. |
| IA-7 | 6 Pruebas | **Alta** | `test/gpe_s6_robustez_test.dart:178` | `flutter test` termina en rojo: «(4) LayoutBuilder: dos columnas…» falla. Si la suite falla, no protege nada. | Revisar la aserción de la línea 178, que no coincide con su comentario. | Alta | Salida de `flutter test`: `+30 -1`. |
| IA-8 | 1 Tema | **Alta** | `test_capturas/capturas_test.dart:146` | `flutter analyze` marca un **error**: `temaSiat` no existe. El tema se renombró a `temaClaro` en `tema_app.dart` y el generador de capturas quedó roto. | Importar `tema/tema_app.dart` y usar `temaClaro`. | Alta | Salida de `flutter analyze`: 1 error. |
| IA-9 | 1 Tema | Media | `lib/tema/tema_app.dart:80, 98, 108` | Hay colores escritos a mano, `const Color(0x00000000)`, en lugar de usar `colorScheme`. | Usar roles del `ColorScheme`. | Media | Grep del eje 1. |
| IA-10 | 1 Tema | Baja | `lib/tema/tema_app.dart:14` | `Color(0xFF910048)` está escrito a mano. | Moverlo al `ColorScheme`. | Baja | Grep del eje 1. |
| IA-11 | 7 Datos sensibles | Media | `lib/screens/login_screen.dart:178` | El grep encuentra `password` en el formulario de inicio de sesión. | Revisar si hay una contraseña escrita en el código. | Baja | Grep del eje 7. |
| IA-12 | 2 Adaptable | Baja | `lib/screens/login_screen.dart:139-140` | El relleno superior es fijo, de 88 px. En horizontal ocupa casi un cuarto de la altura útil antes de mostrar el formulario. | Usar un relleno proporcional, por ejemplo con `LayoutBuilder`, o quitarlo cuando la altura sea menor de 500 px. | Media | Girar el teléfono en el login. |
| IA-13 | 2 Adaptable | Media | `lib/screens/mis_tutorias_screen.dart:123` | Usa `MediaQuery.sizeOf(context)` para decidir el diseño. En paneles debería usarse `LayoutBuilder`. | Cambiar a `LayoutBuilder`. | Baja | Abrir en tableta o en pantalla dividida. |
| IA-14 | 3 Arquitectura | Baja | `login_screen.dart` (365 líneas); `mis_tutorias_screen.dart` (279) | Son archivos de más de 250 líneas que mezclan la interfaz con el estado del formulario, la escritura de la sesión y el acceso de demo. | Separar los widgets privados en archivos propios y mover la lógica al view model. | Media | Salida de `find … wc -l`. |
| IA-15 | 7 Datos sensibles | Baja | `lib/config.dart` (`apiUrl`) | La URL por defecto es `http://`, sin cifrar. Cualquiera en la misma red wifi puede leer las credenciales. | Usar HTTPS en el despliegue de la semana 11. | Media | Revisar la URL del backend desplegado. |
| IA-16 | 5 Estado | Baja | `mis_tutorias_screen.dart:86`; `login_screen.dart:122` | Hay comprobaciones redundantes: `!context.mounted \|\| !mounted`. | Dejar solo `mounted` dentro de un `State`. | Alta | Leer el código. |

## 2) Defectos frente a preferencias (según la IA)

- **Defectos:** IA-1, IA-2, IA-3, IA-4, IA-5, IA-6, IA-7, IA-8, IA-9 y IA-11.
- **Preferencias:** IA-10, IA-12, IA-13, IA-14, IA-15 e IA-16.

## 3) Plan de corrección de la IA (un commit por defecto)

1. IA-1: credenciales de demo fuera del código.
2. IA-8: generador de capturas con `temaClaro`.
3. IA-7: aserción de la prueba de dos columnas.
4. IA-5 + IA-6: repositorio, view model con Provider y prueba unitaria.
5. IA-2 + IA-3 + IA-4: go_router con `redirect` y la sesión como `ChangeNotifier`.
6. IA-9 e IA-10: colores del tema.
