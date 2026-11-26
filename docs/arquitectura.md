# Arquitectura

```
┌───────────────────┐  POST /tutorias (solicitud)      ┌──────────────────┐   SQL    ┌──────────────────┐
│ App Flutter       │ ───────────────────────────────▶ │                  │ ───────▶ │  Base de datos   │
│ (estudiante)      │ ◀─────────────────────────────── │   API REST       │ ◀─────── │  SQLite hoy,     │
└───────────────────┘  sus tutorías (sin riesgo)       │   FastAPI        │          │  PostgreSQL al   │
                                                       │                  │          │  desplegar       │
┌───────────────────┐  PATCH .../estado (Aceptada)     │                  │          └──────────────────┘
│ Web Flutter Web   │ ───────────────────────────────▶ │                  │
│ (docente)         │ ◀─────────────────────────────── │                  │
└───────────────────┘  agenda + riesgo 🟢🟡🔴           └────────┬─────────┘
                                                                │ variables de la cita
                                                                ▼  probabilidad de inasistencia
                                                       ┌──────────────────┐
                                                       │ Modelo de IA     │
                                                       │ árbol de decisión│
                                                       │ scikit-learn     │
                                                       └──────────────────┘
```

## Decisiones

| Parte | Elección | Por qué |
|---|---|---|
| App (estudiante) | Flutter + Dio | Es lo que usamos en Programación Móvil. |
| Web (docente) | Flutter Web | Reutiliza modelos, servicios y widgets de la app. |
| Backend | API propia en FastAPI | Es Python, igual que el modelo: carga el `.joblib` sin convertirlo. |
| Base de datos | SQLite ahora (SQLAlchemy); PostgreSQL al desplegar | SQLite no necesita instalar nada; con SQLAlchemy el cambio es solo la variable `DATABASE_URL`. |
| Modelo | Detrás de la API, no en el teléfono | Se reentrena sin publicar otra versión de la app. |
| Despliegue | Local por ahora; [Render / Railway / servidor UIDE] en la semana [11] | [Confirmar con el grupo y con TI de la UIDE.] |

## Tablas principales (ya implementadas en `backend/app/tablas.py`)

| Tabla | Campos principales | Relación |
|---|---|---|
| `estudiante` | id, correo, nombre, carrera, semestre, promedio | 1 estudiante → muchas tutorías |
| `docente` | id, correo, nombre | 1 docente → muchos horarios |
| `horario` | id, docente_id, materia, inicio, duracion_min, modalidad | 1 horario → 0 o 1 tutoría activa |
| `tutoria` | id, estudiante_id, horario_id, tema, nivel_dificultad, estado, creada_en, asistio, resumen | une estudiante y horario |
| `prediccion` | id, tutoria_id, probabilidad, version_modelo, fecha | 1 tutoría → muchas predicciones |

## Reparto

| Parte | Responsable |
|---|---|
| App: pantalla Mis tutorías | Joseph Cartuche |
| Web del docente (Flutter Web) | Angel Medina |
| Backend | [ ] |
| Modelo de IA | [ ] |
