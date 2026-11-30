# API del SIAT · guía para la app y la web

Backend en FastAPI. Con el backend corriendo, la documentación interactiva (para probar cada endpoint desde el navegador) está en **<http://localhost:8000/docs>**.

| Quién | Qué usa |
|---|---|
| **App móvil** (estudiante) · Joseph | login, horarios, solicitar, mis tutorías, cancelar |
| **Web** (docente) · Angel | login, agenda con riesgo, aceptar / rechazar / reprogramar, asistencia, publicar horarios |

## Usuarios de prueba

Se crean solos la primera vez que arranca el backend. Todos son ficticios.

**Contraseña de todos:** `siat2026`

| Correo | Rol | id |
|---|---|---|
| `estudiante01@uide.edu.ec` … `estudiante06@uide.edu.ec` | estudiante | 1 a 6 |
| `docente01@uide.edu.ec` (Estadística, Cálculo) | docente | 1 |
| `docente02@uide.edu.ec` (Programación I, Estructuras de Datos, Base de Datos) | docente | 2 |
| `docente03@uide.edu.ec` (Anatomía, Bioquímica) | docente | 3 |
| `docente04@uide.edu.ec` (Microeconomía, Contabilidad) | docente | 4 |

Para volver a los datos de prueba iniciales:

```bash
cd backend && python -m app.semilla --reiniciar
```

## Flujo de una tutoría y dónde entra la IA

```
 App (estudiante)              Backend                          Web (docente)
 ────────────────              ───────                          ─────────────
 POST /tutorias  ───────────▶  estado = Pendiente
                                                       ◀──────  GET /docentes/{id}/agenda
                                                       ◀──────  PATCH /tutorias/{id}/estado  (Aceptada)
                               🤖 el árbol de decisión calcula
                                  la probabilidad de inasistencia
                                  y la guarda en `prediccion`
                                                       ──────▶  la agenda muestra el riesgo 🟢🟡🔴
                                                       ◀──────  PATCH /tutorias/{id}/asistencia
                               el dato real servirá para reentrenar
```

El **riesgo solo lo ve el docente**. El endpoint del estudiante no lo devuelve, para no etiquetar al estudiante (LOPDP).

## Endpoints

### Autenticación (HU-01)

`POST /auth/login`

```json
{ "correo": "docente01@uide.edu.ec", "clave": "siat2026" }
```

Respuesta:

```json
{ "id": 1, "rol": "docente", "nombre": "Ing. Andrea Paredes", "correo": "docente01@uide.edu.ec", "carrera": null, "semestre": null }
```

Errores: `400` si el correo no es `@uide.edu.ec` y `401` si el correo o la contraseña son incorrectos (mismo mensaje en ambos casos, para no revelar qué correos existen). Las contraseñas se guardan con PBKDF2, nunca en texto plano.

Si la base de datos es de una versión anterior (sin contraseñas), regenérala con `python -m app.semilla --reiniciar`.

### Horarios (HU-02)

| | |
|---|---|
| `GET /horarios?materia=Estadística&docente_id=1&solo_disponibles=true` | Horarios futuros |
| `POST /horarios` | El docente publica un horario |

```json
{ "docente_id": 1, "materia": "Estadística", "inicio": "2026-12-10T10:00:00", "duracion_min": 60, "modalidad": "Virtual" }
```

Cada horario devuelve `id`, `docente_nombre`, `materia`, `inicio`, `duracion_min`, `modalidad`, `franja_horaria` (Mañana / Tarde / Noche) y `disponible`.

### Solicitar tutoría (HU-03) · app

`POST /tutorias`

```json
{ "estudiante_id": 1, "horario_id": 42, "tema": "Pruebas de hipótesis", "nivel_dificultad": "Alta" }
```

| Respuesta | Cuándo |
|---|---|
| `201` | Queda **Pendiente** |
| `400` | Fuera de 2 h a 30 días de anticipación, o ya tiene 3 pendientes |
| `409` | Horario ocupado: devuelve `{ "detalle": "Horario no disponible", "alternativas": [ …hasta 3 horarios… ] }` |
| `422` | Tema vacío o de más de 300 caracteres |

Otros endpoints del estudiante:

- `GET /estudiantes/{id}/tutorias`: sus tutorías, sin riesgo. Acepta `?escenario=lento|error|vacio` para las demos.
- `PATCH /tutorias/{id}/cancelar`

### Agenda del docente (HU-04) · web

`GET /docentes/{id}/agenda?desde=2026-12-01T00:00:00&estado=Pendiente`

```json
[
  {
    "id": 4, "estado": "Aceptada", "tema": "Pruebas de hipótesis para el proyecto",
    "nivel_dificultad": "Alta", "materia": "Estadística", "inicio": "2026-11-30T10:00:00",
    "duracion_min": 60, "modalidad": "Presencial", "franja_horaria": "Mañana",
    "docente_nombre": "Ing. Andrea Paredes", "asistio": null,
    "estudiante_id": 1, "estudiante_nombre": "Estudiante Uno", "carrera": "Ingeniería de Software",
    "resumen": null,
    "riesgo": { "probabilidad": 0.57, "nivel": "medio", "version_modelo": "arbol-v1", "creada_en": "..." }
  }
]
```

`riesgo` es `null` mientras la tutoría esté **Pendiente**: el modelo se ejecuta al aceptarla.

`PATCH /tutorias/{id}/estado`

```json
{ "estado": "Aceptada" }
{ "estado": "Rechazada" }
{ "estado": "Reprogramada", "nuevo_horario_id": 57 }
```

Devuelve la tutoría con su `riesgo` recién calculado.

### Asistencia (HU-05) · web

`PATCH /tutorias/{id}/asistencia`

```json
{ "asistio": true, "resumen": "Se revisaron los ejercicios 3 a 7." }
```

Solo funciona para tutorías aceptadas que ya ocurrieron.

### IA

`POST /prediccion`: prueba manual del modelo con una cita inventada. Ver el ejemplo en `/docs`.

## Sugerencia para la web (Angel)

Crear el proyecto Flutter Web dentro del repo:

```bash
flutter create --org ec.edu.uide --project-name siat_web --platforms web web
cd web && flutter pub add dio
flutter run -d chrome --dart-define=API_URL=http://localhost:8000
```

Pantallas, en orden:

1. **Login** del docente.
2. **Agenda**: tabla de tutorías con un chip de riesgo (🟢 bajo · 🟡 medio · 🔴 alto) y botones Aceptar / Rechazar en las pendientes.
3. **Registrar asistencia** de las tutorías que ya pasaron.
4. **Publicar horarios.**

Los modelos de Dart (`Tutoria`, servicio con Dio, widgets de estados) se pueden copiar de `app/lib/` y ampliar con los campos `riesgo`, `estudiante_nombre` y `carrera`.
