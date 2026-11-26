"""API REST del SIAT (FastAPI).

Por ahora los datos viven en memoria, cargados del registro de tutorías del
modelo (modelo/datos/tutorias_siat.csv). En la Fase II se pasan a PostgreSQL.

Correr:  uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
Docs:    http://localhost:8000/docs
"""
import sys
import time
from pathlib import Path
from typing import Literal, Optional

import joblib
import pandas as pd
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

RAIZ = Path(__file__).resolve().parents[2]
CARPETA_MODELO = RAIZ / "modelo"
sys.path.append(str(CARPETA_MODELO))  # para que joblib encuentre transformaciones.py

from transformaciones import variables_de_fecha  # noqa: E402

RUTA_MODELO = CARPETA_MODELO / "salidas" / "modelo_inasistencia.joblib"
RUTA_DATOS = CARPETA_MODELO / "datos" / "tutorias_siat.csv"

app = FastAPI(title="SIAT API", version="0.1.0",
              description="Sistema de Tutorías Académicas · UIDE")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


# ---------- Modelo de IA ----------
_modelo = joblib.load(RUTA_MODELO) if RUTA_MODELO.exists() else None


def nivel_de_riesgo(p: float) -> str:
    if p >= 0.6:
        return "alto"
    if p >= 0.4:
        return "medio"
    return "bajo"


def predecir(filas: pd.DataFrame) -> list[float]:
    if _modelo is None:
        raise HTTPException(503, "Modelo no entrenado: corre `python modelo/entrenar.py`")
    X = variables_de_fecha(filas)[_modelo["entradas"]]
    return _modelo["pipeline"].predict_proba(X)[:, 1].round(3).tolist()


# ---------- Datos semilla (en memoria) ----------
def _cargar_tutorias() -> list[dict]:
    df = pd.read_csv(RUTA_DATOS).drop_duplicates("id_tutoria")
    df = df[df["estado_solicitud"] != "Rechazada"].head(12).copy()
    for col in ["carrera", "modalidad"]:
        df[col] = df[col].str.strip().str.title()
    df["carrera"] = df["carrera"].str.replace(" De ", " de ")
    df["estudiante_id"] = "EST-001"  # estudiante de prueba (sin datos personales, LOPDP)
    df["riesgo_inasistencia"] = predecir(df) if _modelo else None
    columnas = ["id_tutoria", "estudiante_id", "fecha_tutoria", "carrera", "materia",
                "modalidad", "franja_horaria", "duracion_min", "estado_solicitud",
                "riesgo_inasistencia"]
    df = df[columnas].astype(object).where(df[columnas].notna(), None)
    return df.to_dict(orient="records")


TUTORIAS = _cargar_tutorias()


# ---------- Esquemas ----------
class Tutoria(BaseModel):
    id_tutoria: str
    estudiante_id: str
    fecha_tutoria: str
    carrera: str
    materia: str
    modalidad: Optional[str]
    franja_horaria: Optional[str]
    duracion_min: Optional[float]
    estado_solicitud: str
    riesgo_inasistencia: Optional[float]


class Cita(BaseModel):
    fecha_tutoria: str = Field(examples=["2026-12-03"])
    carrera: str = Field(examples=["Ingeniería de Software"])
    semestre: int = Field(ge=1, le=10, examples=[5])
    materia: str = Field(examples=["Estadística"])
    modalidad: Literal["Presencial", "Virtual"]
    franja_horaria: Literal["Mañana", "Tarde", "Noche"]
    nivel_dificultad: Literal["Baja", "Media", "Alta"]
    anticipacion_horas: float = Field(ge=2, le=720, examples=[48])
    duracion_min: float = Field(examples=[60])
    longitud_tema: int = Field(ge=1, le=300, examples=[120])
    tutorias_previas: int = Field(ge=0, examples=[2])
    promedio_previo: Optional[float] = Field(default=None, ge=0, le=10, examples=[7.3])
    estado_solicitud: Literal["Aceptada", "Reprogramada"] = "Aceptada"


class Prediccion(BaseModel):
    probabilidad_inasistencia: float
    nivel: Literal["bajo", "medio", "alto"]


# ---------- Endpoints ----------
@app.get("/salud")
def salud():
    return {"estado": "ok", "modelo_cargado": _modelo is not None}


@app.get("/tutorias", response_model=list[Tutoria])
def listar_tutorias(
    estudiante_id: str = "EST-001",
    escenario: Optional[Literal["normal", "vacio", "error", "lento"]] = Query(
        default=None, description="Solo para demos: fuerza los estados de la pantalla"),
):
    """Tutorías de un estudiante. `escenario` permite grabar los estados de carga, error y vacío."""
    if escenario == "lento":
        time.sleep(3)
    if escenario == "error":
        raise HTTPException(500, "Error simulado del servidor")
    if escenario == "vacio":
        return []
    return [t for t in TUTORIAS if t["estudiante_id"] == estudiante_id]


@app.get("/tutorias/{id_tutoria}", response_model=Tutoria)
def obtener_tutoria(id_tutoria: str):
    for t in TUTORIAS:
        if t["id_tutoria"] == id_tutoria:
            return t
    raise HTTPException(404, "Tutoría no encontrada")


@app.post("/prediccion", response_model=Prediccion)
def prediccion(cita: Cita):
    """Probabilidad de que el estudiante NO asista a la cita."""
    p = predecir(pd.DataFrame([cita.model_dump()]))[0]
    return {"probabilidad_inasistencia": p, "nivel": nivel_de_riesgo(p)}
