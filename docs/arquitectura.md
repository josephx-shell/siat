# Arquitectura

```
┌──────────────┐   GET /tutorias            ┌──────────────────┐   consulta    ┌──────────────────┐
│  App Flutter │ ─────────────────────────▶ │  API REST        │ ────────────▶ │  Base de datos   │
│  (Android)   │ ◀───────────────────────── │  FastAPI         │ ◀──────────── │  en memoria hoy  │
└──────────────┘   tutorías + % de riesgo   │                  │   tutorías    │  PostgreSQL en   │
                                            │  POST /prediccion│               │  la Fase II      │
                                            └────────┬─────────┘               └──────────────────┘
                                                     │ datos de la cita
                                                     ▼  probabilidad
                                            ┌──────────────────┐
                                            │  Modelo de IA    │
                                            │  scikit-learn    │
                                            │  (.joblib)       │
                                            └──────────────────┘
```

## Decisiones

| Parte | Elección | Por qué |
|---|---|---|
| App | Flutter + Dio | Es lo que usamos en Programación Móvil. |
| Backend | API propia en FastAPI | Es Python, igual que el modelo: carga el `.joblib` sin convertirlo. |
| Base de datos | En memoria ahora; PostgreSQL en la Fase II | Para la Fase I bastan los datos de prueba. |
| Modelo | Detrás de la API, no en el teléfono | Se reentrena sin publicar otra versión de la app. |
| Despliegue | Local por ahora; [Render / Railway / servidor UIDE] en la semana [11] | [Confirmar con el grupo y con TI de la UIDE.] |

## Tablas principales (PostgreSQL, Fase II)

| Tabla | Campos principales | Relación |
|---|---|---|
| `estudiante` | id, carrera, semestre, promedio | 1 estudiante → muchas tutorías |
| `docente` | id, materias | 1 docente → muchos horarios |
| `horario` | id, docente_id, fecha, franja, modalidad | 1 horario → 0 o 1 tutoría |
| `tutoria` | id, estudiante_id, horario_id, materia, tema, estado, asistio | une estudiante y horario |
| `prediccion` | id, tutoria_id, probabilidad, version_modelo, fecha | 1 tutoría → muchas predicciones |

## Reparto

| Parte | Responsable |
|---|---|
| App: pantalla Mis tutorías | Joseph Cartuche |
| App: [pantalla] | Angel Medina |
| Backend | [ ] |
| Modelo de IA | [ ] |
