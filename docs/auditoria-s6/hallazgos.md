# Pasos 3 y 4 · Hallazgos verificados

- **Commit auditado ("antes"):** `2a57b34` (rama `auditoria-s6`, incluye la rama de Angel).
- **Commit después de las correcciones:** `4d9877b`.
- **Reporte de la IA sin verificar:** [`reporte_ia_joseph.md`](reporte_ia_joseph.md).

Cada hallazgo de la IA se comprobó en el código o con un comando.
**Confirmado** quiere decir que el defecto existe. **Falso positivo** quiere decir que la IA se equivocó. **Preferencia** quiere decir que no hay defecto, solo otra forma de hacerlo.

> ⚠️ Faltan las 7 pruebas en el teléfono: claro/oscuro, horizontal, letra máxima, tableta o pantalla dividida, modo avión, cerrar sesión + atrás, y `:id` inexistente.
> Cada integrante las hace en su teléfono y anota el resultado en la sección 3.
> Las filas marcadas «(teléfono)» se confirman o se descartan con esas pruebas.

## 1) Verificación de cada hallazgo de la IA

| # IA | Veredicto | Severidad real | Cómo se comprobó |
|---|---|---|---|
| IA-1 | **Confirmado** | Alta | `login_screen.dart:11-12` tenía `_claveDemo = 'siat2026'`. Es la contraseña real de las cuentas de demo del backend. |
| IA-2 | **Exagerado** | Media | Es cierto que «Administración» abre sin sesión (`main.dart:73-82`). Pero esa pantalla es un marcador «En construcción», sin datos ni llamadas al backend. Hoy no expone nada; será Alta cuando tenga datos. |
| IA-3 | **Confirmado** | Media | El grep del eje 4 da 12 líneas con `Navigator`/`MaterialPageRoute`. No hay `router.dart`, `redirect` ni `errorBuilder`. Por eso la prueba «`:id` inexistente» no aplica todavía: no hay rutas con parámetros. |
| IA-4 | **Confirmado** | Media | `sesion.dart`: `Sesion.actual` es un singleton sin `ChangeNotifier`. |
| IA-5 | **Confirmado** | Media | Las pantallas hacían `widget.servicio ?? TutoriaService()` y guardaban la lista. |
| IA-6 | **Confirmado** | Media | `grep -r ViewModel test/` salía vacío. |
| IA-7 | **Exagerado** | Media | La prueba falla (`+30 -1`), pero la app funciona. El error está en la aserción (busca una `Row` que ya es `Column`), no en la pantalla. |
| IA-8 | **Exagerado** | Media | Es real (`temaSiat` no existe), pero rompe el generador de capturas (`test_capturas/`), no la app. |
| IA-9 | **Falso positivo** | — | `Color(0x00000000)` es *transparente* (quita la sombra o tinte de M3). No cambia entre claro y oscuro, así que no rompe el modo oscuro. El grep no distingue esto. |
| IA-10 | **Falso positivo** | — | `Color(0xFF910048)` es la *semilla* de `ColorScheme.fromSeed`: el único color fijo permitido, del que salen todos los roles. |
| IA-11 | **Falso positivo** | — | `AutofillHints.password` es una pista de autocompletar, no una contraseña. La IA mandó a «revisar», y la contraseña real (IA-1) se le escapó al grep porque se llamaba `_claveDemo`, no `password`. |
| IA-12 | Preferencia (probado en el teléfono) | Baja | Relleno superior fijo de 88 px en el login. Se ve al girar el teléfono. |
| IA-13 | **Falso positivo** | — | `MediaQuery.sizeOf` es correcto *aquí*: decide la navegación global (barra o riel) por el ancho de la ventana. `LayoutBuilder` ya se usa donde corresponde, en el detalle (840 px del widget). |
| IA-14 | Preferencia | Baja | Archivos de 365 y 279 líneas. Se reduce con los view models. |
| IA-15 | Preferencia | Baja | `http://` solo en desarrollo local; HTTPS va con el despliegue (semana 11). |
| IA-16 | Preferencia | Baja | `!context.mounted \|\| !mounted` es redundante pero no es un error. Se quitó al pasar al view model. |

### Falsos positivos y exageraciones de la IA (lo que pide la guía)

1. **IA-11 + IA-1:** la IA confió en el grep del eje 7. Marcó como sospechoso `AutofillHints.password`, que es inofensivo. La contraseña real, `_claveDemo = 'siat2026'`, no aparecía en el grep porque la variable se llama «clave». Solo se encontró leyendo el archivo. **Lección:** el grep encuentra palabras, no secretos.
2. **IA-9:** la IA trató `Color(0x00000000)` como «color escrito a mano que rompe el modo oscuro». Es transparente y es igual en los dos modos.
3. **IA-13:** la IA aplicó la regla «usa LayoutBuilder» sin mirar qué decide esa pantalla. Para la navegación global el ancho correcto es el de la ventana.
4. **IA-2, IA-7 e IA-8:** la IA las puso en Alta. Son reales, pero ninguna expone datos ni rompe la app para el usuario. Las bajamos a Media.

## 2) Tabla de hallazgos (ordenada por severidad)

| # | Eje | Sev. | Evidencia | Causa | Corrección | Verificación | Responsable | Issue / commit |
|---|---|---|---|---|---|---|---|---|
| H1 | 7 Datos sensibles | **Alta** | `login_screen.dart:11-12`: `_claveDemo = 'siat2026'` | El acceso «Soy tutor» se hizo rápido para la demo y la clave quedó en el código. | `CuentaDemo.desdeEntorno()` con `--dart-define`; sin ella el botón no aparece. | `grep -rn siat2026 app/lib` → 0. Prueba «sin --dart-define no aparece Soy tutor». | Joseph | #1 · `68027ce` |
| H2 | 6 Pruebas | Media | `flutter analyze`: 1 error en `capturas_test.dart:146` | `temaSiat()` se renombró a `temaClaro` y no se actualizó el generador. | Usar `temaClaro`. | `flutter analyze` → *No issues found*. | Joseph | #2 · `24f4ba5` |
| H3 | 6 Pruebas | Media | `flutter test`: `+30 -1`, `gpe_s6_robustez_test.dart:178` | El encabezado del detalle pasó de `Row` a `Column` y la aserción no se cambió. | Corregir la aserción para que coincida con su comentario. | `flutter test`: +38, todas pasan. | Joseph | #3 · `4d9877b` |
| H4 | 3 Arquitectura | Media | `mis_tutorias_screen.dart:29, 63-66`: la pantalla crea `TutoriaService` y guarda la lista | No había capa de repositorio ni view model. | `TutoriaRepository` + `MisTutoriasViewModel extends ChangeNotifier`. | Grep del eje 5: de 0 a 4 líneas. Suite verde salvo H3. | Joseph | #4 · `b029cb2` |
| H5 | 5 Estado | Media | Grep del eje 5 = 0: la lista vivía en un `State` con `FutureBuilder` | Lo mismo que H4. | `ChangeNotifierProvider` + `context.watch` / `context.read`. | Misma verificación que H4. | Joseph | #4 · `b029cb2` |
| H6 | 6 Pruebas | Media | `grep -r ViewModel test/` vacío | Solo había pruebas de widgets. | `test/mis_tutorias_view_model_test.dart`, 6 pruebas con `_RepositorioFalso`. | `flutter test` de `+30` a `+37`. | Joseph | #5 · `389a974` |
| H7 | 4 Navegación | Media | `main.dart:73-82`: «Administración» abre sin sesión. 12 líneas de `Navigator`. | No hay router con `redirect`. | go_router con `router.dart`, `redirect` y `errorBuilder` (ver plan). | Prueba «cerrar sesión + atrás» y «`:id` inexistente». | Angel + Joseph | #6 · plan, semana 9 |
| H8 | 5 Estado | Media | `sesion.dart`: `Sesion.actual` global sin avisos | Se hizo antes de ver Provider. | `SesionViewModel extends ChangeNotifier` como `refreshListenable`. | El router redirige solo al cerrar sesión. | Joseph | #7 · plan, semana 9 |
| H9 | 2 Adaptable | Baja (preferencia tras la prueba) | `login_screen.dart:139-140`: relleno superior fijo de 88 px | Medida tomada del Figma vertical. | Reducirlo cuando la altura es menor de 500 px. | Prueba «horizontal». | Angel | plan, semana 10 |
| H10 | 1 Tema | — (falso positivo) | Grep del eje 1: 5 líneas, todas semilla, transparente o comentario | — | Ninguna. | Prueba «claro/oscuro» en el teléfono. | Angel | — |

## 3) Pruebas en el teléfono (cada integrante)

| Prueba | Joseph (iPhone) | Angel (___) |
|---|---|---|
| Claro / oscuro | ✅ Pasa. Login, lista y detalle legibles; chips con contraste en los dos modos (capturas 01, 02, 05, 06, 08, 09). | |
| Horizontal | ✅ Pasa. El login se desplaza sin desborde (03); en Mis tutorías la barra pasa a riel a la izquierda (12). | |
| Letra máxima | ✅ Pasa. La insignia «Pendiente» baja de línea y los datos se apilan; nada cortado (13). | |
| Tableta o pantalla dividida | No aplica en iPhone (no hay pantalla dividida). Cubierto con las pruebas de widget de 600 y 840 px. | |
| Modo avión | ✅ Pasa. «No pudimos cargar tus datos» con «Reintentar» (11). | |
| Cerrar sesión + atrás | ✅ Pasa. Queda en el login; el gesto atrás no vuelve a Mis tutorías (07). | |
| `:id` inexistente | No aplica: sin rutas con parámetro (H7). | No aplica |

**Extra:** «Soy tutor» entra como Ing. Andrea Paredes sin escribir nada (04): evidencia de H1 en la app real. Con `.edu.ed` el formulario avisa «Usa tu correo @uide.edu.ec» (10).

Las capturas están en [`capturas/antes/`](capturas/antes/).
