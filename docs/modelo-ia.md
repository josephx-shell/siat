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
- **Herramienta:** scikit-learn, con una regresión logística y `class_weight="balanced"`.
- **División:** 80 % entrenamiento y 20 % prueba, estratificada, más validación cruzada de 5 pliegues.

## Métricas actuales

Las genera `entrenar.py` en `modelo/salidas/metricas.json`.

| Métrica (clase "no asiste") | Valor |
|---|---|
| Exactitud | 0,59 |
| Precisión | 0,25 |
| Recall | 0,63 |
| F1 | 0,36 |
| AUC (prueba) | 0,64 |
| AUC (validación cruzada) | 0,55 |

Un modelo que siempre dice "asiste" logra 0,82 de exactitud y 0,50 de AUC: por eso medimos F1 y AUC.

**Meta para la semana 14:** AUC ≥ [0,75] y recall ≥ [0,70] con datos reales. Para llegar: agregar el historial de inasistencias del estudiante, probar SMOTE y modelos de boosting, y ajustar el umbral.

## Consumo en la app

El modelo **no va dentro del teléfono**. El backend carga `modelo_inasistencia.joblib` y lo expone de dos formas:

- `GET /tutorias` devuelve cada tutoría con su `riesgo_inasistencia`.
- `POST /prediccion` recibe los datos de una cita y responde `{ "probabilidad_inasistencia": 0.57, "nivel": "medio" }`.
