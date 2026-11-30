# SIAT · Sistema de Tutorías Académicas

Proyecto integrador de quinto nivel · Ingeniería en Tecnologías de la Información · UIDE

App móvil para **solicitar, agendar, registrar y dar seguimiento a las tutorías académicas** de la UIDE. Incluye un modelo de IA que estima la **probabilidad de que un estudiante no asista** a su tutoría, para enviar primero los recordatorios a las citas de mayor riesgo.

| | |
|---|---|
| **Grupo** | [N] |
| **Integrantes** | Angel Medina · Joseph Cartuche |
| **Cliente** | [Coordinación académica UIDE — nombre y cargo del contacto] |
| **Estado** | Fase I: pantallas individuales con API, backend local y primer modelo entrenado |

---

## Estructura del repositorio

```
siat/
├─ app/        App móvil en Flutter para el estudiante (pantalla "Mis tutorías")
├─ web/        Web en Flutter Web para el docente (a cargo de Angel; ver docs/api.md)
├─ backend/    API REST en FastAPI + base de datos (SQLite ahora, PostgreSQL al desplegar)
├─ modelo/     Datos, notebook de EDA, script de entrenamiento y modelo entrenado
└─ docs/       Arquitectura, modelo de IA y evidencias (videos y capturas)
```

## Requisitos

| Herramienta | Versión |
|---|---|
| Flutter | 3.x (Dart 3) |
| Python | 3.9 o superior |
| Android Studio o un teléfono Android | con depuración USB activada |

---

## Cómo correr el proyecto

El orden importa: primero el modelo, después el backend (que lo carga) y al final la app (que llama al backend).

### 1. Entrenar el modelo

```bash
cd modelo
python3 -m venv .venv
source .venv/bin/activate        # En Windows: .venv\Scripts\activate
pip install -r requirements.txt
python entrenar.py
```

Genera `modelo/salidas/modelo_inasistencia.joblib` e imprime las métricas, que también quedan en `modelo/salidas/metricas.json`.

### 2. Levantar el backend

En otra terminal:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Abre <http://localhost:8000/docs> para probar la API desde el navegador.

La primera vez crea la base de datos `backend/siat.db` (SQLite) con usuarios y tutorías de prueba.

| Método | Ruta | Qué hace |
|---|---|---|
| POST | `/auth/login` | Entrada con el correo institucional (HU-01) |
| GET / POST | `/horarios` | Ver y publicar horarios de tutoría (HU-02) |
| POST | `/tutorias` | El estudiante solicita una tutoría (HU-03) |
| GET | `/estudiantes/{id}/tutorias` | Tutorías del estudiante (app móvil) |
| GET | `/docentes/{id}/agenda` | Agenda del docente con el **riesgo calculado por la IA** (web) |
| PATCH | `/tutorias/{id}/estado` | Aceptar, rechazar o reprogramar; al aceptar se ejecuta el modelo (HU-04) |
| PATCH | `/tutorias/{id}/asistencia` | Registrar asistencia y resumen (HU-05) |
| POST | `/prediccion` | Prueba manual del modelo |

El detalle de cada endpoint, los usuarios de prueba y el flujo están en [docs/api.md](docs/api.md).

Pruebas del backend:

```bash
cd backend && pytest -q
```

### 3. Correr la app

```bash
cd app
flutter pub get
flutter run
```

La app busca el backend en `http://10.0.2.2:8000`, que es el computador visto desde el **emulador de Android**. Para otros casos:

```bash
# Teléfono físico conectado a la misma red wifi que el computador
flutter run --dart-define=API_URL=http://192.168.1.20:8000

# Simulador de iOS
flutter run --dart-define=API_URL=http://localhost:8000
```

Para saber la IP del computador: `ipconfig getifaddr en0` en macOS, o `ipconfig` en Windows.

### 4. Grabar los estados de la pantalla

El backend acepta un parámetro de demo para forzar cada estado sin apagar nada:

```bash
flutter run --dart-define=ESCENARIO=lento    # carga (tarda 3 s)
flutter run --dart-define=ESCENARIO=error    # error del servidor
flutter run --dart-define=ESCENARIO=vacio    # lista vacía
flutter run                                  # con datos
```

### 5. Pruebas

```bash
cd app && flutter test
```

---

## Diagrama de navegación

### App del estudiante (Joseph)

```
┌──────────────┐  pushReplacement            ┌──────────────────┐  push(MaterialPageRoute)     ┌────────────────────┐
│ E1 · Login   │ ──────────────────────────▶ │  Mis tutorías    │ ───────────────────────────▶ │ Detalle de tutoría │
│              │  Usuario (id, rol, nombre)  │  (lista)         │  Tutoria (constructor,       │  [Cancelar tutoría]│
└──────────────┘  · no se vuelve al login    │                  │   required)                  │                    │
       ▲                                     │                  │ ◀─────────────────────────── │                    │
       │  pushAndRemoveUntil                 │                  │  pop(Tutoria actualizada)    │                    │
       └──────────────────────────────────── │                  │  o null si no cambió nada    │                    │
          cerrar sesión · borra la pila      └──────────────────┘  (flecha y gesto atrás)      └────────────────────┘
                                                      │
                                                      └─ SnackBar «Tutoría … cancelada» en la lista
```

| Dato que cambia | Dónde vive | Cómo se entera la otra pantalla |
|---|---|---|
| Estado de la tutoría (p. ej. `Cancelada`) | `_tutoria` en el `State` del detalle | El detalle la devuelve con `pop(valor)`; la lista la recibe con `await push`, comprueba `mounted` y reemplaza el elemento en `_tutorias`. |
| Lista de tutorías | `_tutorias` en el `State` de «Mis tutorías» | Se carga de la API al abrir y se actualiza al volver del detalle. |

### Web del docente (Angel)

_Pendiente._

---

## Modelo de IA (resumen)

- **Tarea:** clasificación binaria, asiste o no asiste. El docente ve la probabilidad como riesgo bajo, medio o alto.
- **Datos:** 1.525 solicitudes de tutoría (abril a octubre de 2026), **simuladas** con las reglas del SRS mientras llegan los datos reales.
- **Modelo:** **árbol de decisión** con `class_weight="balanced"` y profundidad elegida con `GridSearchCV`, dentro de un `Pipeline` de scikit-learn que repite la limpieza del EDA. Se compara con una regresión logística como referencia.
- **Métrica:** F1 y AUC de la clase "no asiste". La exactitud no sirve porque el 82 % sí asiste.
- **Resultado actual:** AUC 0,58 en prueba y 0,58 en validación cruzada (la logística da 0,55 en validación cruzada). La meta para la semana 14 es AUC ≥ [0,75] con datos reales.
- **Cuándo se ejecuta:** cuando el docente acepta o reprograma una tutoría. El resultado se guarda en la tabla `prediccion`.

Detalle completo en [docs/modelo-ia.md](docs/modelo-ia.md).

## Evidencias

Videos de cada pantalla funcionando en el teléfono: [docs/evidencias.md](docs/evidencias.md).

## Documentación

- [API y guía para la web](docs/api.md)
- [Arquitectura](docs/arquitectura.md)
- [Modelo de IA](docs/modelo-ia.md)
- [Evidencias](docs/evidencias.md)

## Protección de datos (LOPDP)

El repositorio no contiene nombres, cédulas ni correos. Los identificadores de tutoría y de estudiante son seudónimos, y el ID del docente no se usa para entrenar el modelo.
