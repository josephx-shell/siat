# Modelo de IA

## Para qué sirve

Estima la **probabilidad de que un estudiante no asista** a una tutoría aceptada. El SIAT la usa para enviar primero los recordatorios (RF-06) a las citas con más riesgo, y el docente la ve en su agenda.

**¿Por qué no un `if`?** En el EDA ninguna variable sola explica la inasistencia: la modalidad virtual y la franja nocturna influyen, pero con correlaciones débiles. El modelo combina todas las variables a la vez.

## Datos

| | |
|---|---|
| Archivo | `modelo/datos/tutorias_siat.csv` |
| Registros | 1.525 solicitudes (abril a octubre de 2026) |
| Variables | 19 |
| Origen | **Simulado** a partir de las reglas del SRS, porque el SIAT está en Sprint 1 |
| Datos reales | Se piden a [Coordinación académica]; se esperan en la semana [8] |
| LOPDP | Sin nombres, cédulas ni correos; IDs seudonimizados; `id_docente` no se usa |

## Preprocesamiento

Lo explica paso a paso el notebook `modelo/notebooks/01_EDA_Preprocesamiento.ipynb`, y `modelo/entrenar.py` lo repite dentro de un `Pipeline`:

1. Quitar duplicados, unificar texto y excluir las tutorías rechazadas.
2. Variables de fecha: día de la semana, mes y fin de semana.
3. Atípicos: anticipación recortada a 2–720 h (HU-03) con transformación logarítmica; duración y tutorías previas winsorizadas.
4. Faltantes: KNN para las numéricas y la moda para las categóricas.
5. Codificación: ordinal para dificultad y franja; One-Hot para carrera, materia, modalidad y estado.
6. Escalado con `StandardScaler`, ajustado solo con el conjunto de entrenamiento.

`nota_posterior` y `satisfaccion` se eliminan porque se conocen **después** de la tutoría (fuga de información).

## Entrenamiento

- **Dónde:** local o Google Colab, con `python entrenar.py`.
- **Modelo:** **árbol de decisión** (`DecisionTreeClassifier`, `class_weight="balanced"`). Se eligió porque se puede explicar: sus reglas dicen por qué una cita tiene riesgo alto.
- **Hiperparámetros:** `GridSearchCV` prueba `max_depth` de 2 a 8 y `min_samples_leaf` de 5 a 40 con validación cruzada de 5 pliegues. Ganó `max_depth=2`, `min_samples_leaf=40`.
- **Referencia:** una regresión logística con el mismo preprocesamiento.
- **División:** 80 % entrenamiento y 20 % prueba, estratificada.

## Métricas actuales

Las genera `entrenar.py` en `modelo/salidas/metricas.json`.

| Métrica (clase "no asiste") | Árbol de decisión | Regresión logística |
|---|---|---|
| Exactitud | 0,55 | 0,59 |
| Precisión | 0,23 | 0,25 |
| Recall | 0,65 | 0,63 |
| F1 | 0,34 | 0,36 |
| AUC (prueba) | 0,58 | 0,64 |
| **AUC (validación cruzada)** | **0,58** | 0,55 |

En validación cruzada, la medida más estable, el árbol supera a la logística. Un modelo que siempre dice "asiste" logra 0,82 de exactitud y 0,50 de AUC: por eso medimos F1 y AUC.

**Reglas del árbol** (en `modelo/salidas/reglas_arbol.txt`): decide con tres variables, en este orden de importancia: carrera Psicología (0,43), modalidad presencial (0,35) y mes (0,22). Con los datos simulados, las tutorías presenciales fuera de Psicología son las de más riesgo.

**Meta para la semana 14:** AUC ≥ [0,75] y recall ≥ [0,70] con datos reales. Para llegar: agregar el historial de inasistencias del estudiante, probar SMOTE, ajustar el umbral y reentrenar con la asistencia que registren los docentes en el SIAT.

## Consumo en la app

El modelo **no va dentro del teléfono**. El backend carga `modelo_inasistencia.joblib` (ver `backend/app/ia.py`):

1. Cuando el docente **acepta o reprograma** una tutoría (`PATCH /tutorias/{id}/estado`), el backend arma las variables a partir de las tablas (carrera y semestre del estudiante, materia, modalidad y franja del horario, anticipación, longitud del tema, tutorías previas, etc.).
2. El árbol calcula la probabilidad de inasistencia y se guarda en la tabla `prediccion`, con la versión del modelo.
3. El docente la ve en su agenda web (`GET /docentes/{id}/agenda`) como riesgo bajo (< 0,4), medio (0,4–0,6) o alto (≥ 0,6).
4. El estudiante **no** ve su riesgo (LOPDP).
5. Cuando el docente registra la asistencia real (`PATCH /tutorias/{id}/asistencia`), ese dato queda listo para reentrenar el modelo.

`POST /prediccion` permite probar el modelo a mano con una cita inventada.
