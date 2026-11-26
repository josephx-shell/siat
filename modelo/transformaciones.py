"""Funciones compartidas entre el entrenamiento (entrenar.py) y el backend.

Viven en un módulo aparte para que el Pipeline guardado con joblib pueda
cargarse desde el backend: joblib guarda la referencia a estas funciones.
"""
import numpy as np
import pandas as pd

NUMERICAS = ["semestre", "duracion_min", "longitud_tema", "tutorias_previas",
             "promedio_previo", "anticipacion_horas", "dia_semana", "mes", "fin_de_semana"]
ORDINALES = ["nivel_dificultad", "franja_horaria"]
NOMINALES = ["carrera", "materia", "modalidad", "estado_solicitud"]


def variables_de_fecha(df: pd.DataFrame) -> pd.DataFrame:
    """Crea día de la semana, mes y fin de semana a partir de fecha_tutoria."""
    fecha = pd.to_datetime(df["fecha_tutoria"])
    df = df.copy()
    df["dia_semana"] = fecha.dt.dayofweek
    df["mes"] = fecha.dt.month
    df["fin_de_semana"] = (df["dia_semana"] >= 5).astype(int)
    return df


def recortar(X):
    """Reglas de negocio y winsorización (paso 3.1 del notebook de EDA)."""
    X = pd.DataFrame(X, columns=NUMERICAS).copy()
    X["anticipacion_horas"] = np.log1p(X["anticipacion_horas"].clip(2, 720))  # HU-03: 2 h a 30 días
    X["duracion_min"] = X["duracion_min"].clip(30, 120)
    X["tutorias_previas"] = X["tutorias_previas"].clip(0, 10)
    return X
