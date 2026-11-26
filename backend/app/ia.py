"""Conexión entre el backend y el modelo de IA (árbol de decisión).

Convierte una tutoría de la base de datos en la fila de variables que espera
el modelo y devuelve la probabilidad de que el estudiante NO asista.
"""
import sys
from datetime import datetime
from pathlib import Path
from typing import Optional

import joblib
import pandas as pd
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .tablas import ACEPTADA, RECHAZADA, CANCELADA, Horario, Prediccion, Tutoria

CARPETA_MODELO = Path(__file__).resolve().parents[2] / "modelo"
sys.path.append(str(CARPETA_MODELO))  # joblib necesita encontrar transformaciones.py

from transformaciones import variables_de_fecha  # noqa: E402

RUTA_MODELO = CARPETA_MODELO / "salidas" / "modelo_inasistencia.joblib"
_modelo = joblib.load(RUTA_MODELO) if RUTA_MODELO.exists() else None


def modelo_cargado() -> bool:
    return _modelo is not None


def version_modelo() -> Optional[str]:
    return _modelo.get("version", "sin-version") if _modelo else None


def nivel_de_riesgo(p: float) -> str:
    if p >= 0.6:
        return "alto"
    if p >= 0.4:
        return "medio"
    return "bajo"


def predecir_filas(filas: pd.DataFrame) -> list:
    """Probabilidad de inasistencia para cada fila (columnas como en el CSV de entrenamiento)."""
    if _modelo is None:
        raise RuntimeError("Modelo no entrenado: corre `python modelo/entrenar.py`")
    X = variables_de_fecha(filas)[_modelo["entradas"]]
    return _modelo["pipeline"].predict_proba(X)[:, 1].round(3).tolist()


def _tutorias_previas(sesion: Session, t: Tutoria) -> int:
    """Tutorías del estudiante anteriores a esta (sin contar rechazadas ni canceladas)."""
    consulta = (
        select(func.count(Tutoria.id))
        .join(Horario)
        .where(Tutoria.estudiante_id == t.estudiante_id,
               Tutoria.id != t.id,
               Tutoria.estado.notin_([RECHAZADA, CANCELADA]),
               Horario.inicio < t.horario.inicio)
    )
    return sesion.scalar(consulta) or 0


def variables_de_tutoria(sesion: Session, t: Tutoria) -> dict:
    """Arma las variables del modelo a partir de las tablas."""
    h, e = t.horario, t.estudiante
    anticipacion = (h.inicio - t.creada_en).total_seconds() / 3600
    return {
        "fecha_tutoria": h.inicio.date().isoformat(),
        "carrera": e.carrera,
        "semestre": e.semestre,
        "materia": h.materia,
        "modalidad": h.modalidad,
        "franja_horaria": h.franja_horaria,
        "nivel_dificultad": t.nivel_dificultad,
        "anticipacion_horas": max(anticipacion, 0),
        "duracion_min": h.duracion_min,
        "longitud_tema": len(t.tema),
        "tutorias_previas": _tutorias_previas(sesion, t),
        "promedio_previo": e.promedio,
        # El modelo se entrenó con tutorías aceptadas o reprogramadas
        "estado_solicitud": t.estado if t.estado != "Pendiente" else ACEPTADA,
    }


def predecir_y_guardar(sesion: Session, t: Tutoria) -> Optional[Prediccion]:
    """Calcula el riesgo de una tutoría y lo guarda en la tabla prediccion."""
    if _modelo is None:
        return None
    p = predecir_filas(pd.DataFrame([variables_de_tutoria(sesion, t)]))[0]
    pred = Prediccion(tutoria=t, probabilidad=p, nivel=nivel_de_riesgo(p),
                      version_modelo=version_modelo(), creada_en=datetime.now())
    sesion.add(pred)
    return pred
