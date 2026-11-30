"""Esquemas de entrada y salida de la API (Pydantic).

Son el "contrato" entre el backend, la app móvil y la web.
"""
from datetime import datetime
from typing import List, Literal, Optional

from pydantic import BaseModel, ConfigDict, Field

Modalidad = Literal["Presencial", "Virtual"]
Dificultad = Literal["Baja", "Media", "Alta"]
NivelRiesgo = Literal["bajo", "medio", "alto"]


class _Base(BaseModel):
    model_config = ConfigDict(from_attributes=True)


# ---------- Autenticación ----------
class LoginEntrada(BaseModel):
    correo: str = Field(examples=["estudiante01@uide.edu.ec"])
    clave: str = Field(min_length=1, examples=["siat2026"])


class Usuario(BaseModel):
    id: int
    rol: Literal["estudiante", "docente"]
    nombre: str
    correo: str
    carrera: Optional[str] = None
    semestre: Optional[int] = None


# ---------- Horarios ----------
class HorarioEntrada(BaseModel):
    docente_id: int
    materia: str = Field(examples=["Estadística"])
    inicio: datetime = Field(examples=["2026-12-03T10:00:00"])
    duracion_min: int = Field(default=60, ge=15, le=180)
    modalidad: Modalidad


class HorarioSalida(_Base):
    id: int
    docente_id: int
    docente_nombre: str
    materia: str
    inicio: datetime
    duracion_min: int
    modalidad: str
    franja_horaria: str
    disponible: bool


# ---------- Tutorías ----------
class SolicitudEntrada(BaseModel):
    """HU-03: el estudiante solicita una tutoría en un horario publicado."""
    estudiante_id: int
    horario_id: int
    tema: str = Field(min_length=1, max_length=300)
    nivel_dificultad: Dificultad = "Media"


class CambioEstadoEntrada(BaseModel):
    """HU-04: el docente acepta, rechaza o reprograma."""
    estado: Literal["Aceptada", "Rechazada", "Reprogramada"]
    nuevo_horario_id: Optional[int] = Field(
        default=None, description="Obligatorio si el estado es Reprogramada")


class AsistenciaEntrada(BaseModel):
    """HU-05: el docente registra asistencia y resumen."""
    asistio: bool
    resumen: Optional[str] = Field(default=None, max_length=2000)


class Riesgo(_Base):
    probabilidad: float
    nivel: NivelRiesgo
    version_modelo: str
    creada_en: datetime


class TutoriaEstudiante(_Base):
    """Lo que ve el estudiante (app móvil): sin el riesgo de inasistencia."""
    id: int
    estado: str
    tema: str
    nivel_dificultad: str
    materia: str
    inicio: datetime
    duracion_min: int
    modalidad: str
    franja_horaria: str
    docente_nombre: str
    asistio: Optional[bool] = None


class TutoriaDocente(TutoriaEstudiante):
    """Lo que ve el docente (web): incluye al estudiante y el riesgo calculado por la IA."""
    estudiante_id: int
    estudiante_nombre: str
    carrera: str
    resumen: Optional[str] = None
    riesgo: Optional[Riesgo] = None


class ErrorHorarioOcupado(BaseModel):
    detalle: str
    alternativas: List[HorarioSalida]


# ---------- Predicción manual ----------
class Cita(BaseModel):
    fecha_tutoria: str = Field(examples=["2026-12-03"])
    carrera: str = Field(examples=["Ingeniería de Software"])
    semestre: int = Field(ge=1, le=10, examples=[5])
    materia: str = Field(examples=["Estadística"])
    modalidad: Modalidad
    franja_horaria: Literal["Mañana", "Tarde", "Noche"]
    nivel_dificultad: Dificultad
    anticipacion_horas: float = Field(ge=2, le=720, examples=[48])
    duracion_min: float = Field(examples=[60])
    longitud_tema: int = Field(ge=1, le=300, examples=[120])
    tutorias_previas: int = Field(ge=0, examples=[2])
    promedio_previo: Optional[float] = Field(default=None, ge=0, le=10, examples=[7.3])
    estado_solicitud: Literal["Aceptada", "Reprogramada"] = "Aceptada"


class PrediccionSalida(BaseModel):
    probabilidad_inasistencia: float
    nivel: NivelRiesgo
