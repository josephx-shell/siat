# Evidencias · Fase I

Cada integrante muestra su pantalla corriendo en el teléfono, consumiendo la API y con sus cuatro estados: carga, error, vacío y con datos.

> Subir los videos a YouTube (no listado) o a Google Drive con permiso "cualquier persona con el enlace", y pegar el enlace abajo. Las capturas van en `docs/capturas/`.

## Repositorio

- **GitHub:** [https://github.com/[usuario]/siat](https://github.com/[usuario]/siat)

## Pantallas

| Integrante | Pantalla | API que consume | Video |
|---|---|---|---|
| Joseph Cartuche | Mis tutorías | `GET /tutorias` (backend propio, FastAPI) | [enlace al video] |
| Angel Medina | [nombre de la pantalla] | [endpoint] | [enlace al video] |

## Capturas por estado

### Joseph Cartuche · Mis tutorías

| Carga | Error | Vacío | Con datos |
|---|---|---|---|
| ![Carga](capturas/joseph-carga.png) | ![Error](capturas/joseph-error.png) | ![Vacío](capturas/joseph-vacio.png) | ![Con datos](capturas/joseph-datos.png) |

### Angel Medina · [pantalla]

| Carga | Error | Vacío | Con datos |
|---|---|---|---|
| ![Carga](capturas/angel-carga.png) | ![Error](capturas/angel-error.png) | ![Vacío](capturas/angel-vacio.png) | ![Con datos](capturas/angel-datos.png) |

## Cómo grabamos cada estado

Con el backend corriendo, se lanza la app con el escenario que se quiere mostrar:

| Estado | Comando |
|---|---|
| Carga | `flutter run --dart-define=ESCENARIO=lento` |
| Error | `flutter run --dart-define=ESCENARIO=error` (o apagar el backend) |
| Vacío | `flutter run --dart-define=ESCENARIO=vacio` |
| Con datos | `flutter run` |

## Modelo de IA

| Evidencia | Dónde está |
|---|---|
| Notebook de EDA y preprocesamiento | [modelo/notebooks/01_EDA_Preprocesamiento.ipynb](../modelo/notebooks/01_EDA_Preprocesamiento.ipynb) |
| Script de entrenamiento | [modelo/entrenar.py](../modelo/entrenar.py) |
| Métricas del modelo | [modelo/salidas/metricas.json](../modelo/salidas/metricas.json) |
| Endpoint de predicción | `POST /prediccion` en [backend/app/main.py](../backend/app/main.py) |
