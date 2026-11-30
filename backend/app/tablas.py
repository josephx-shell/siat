"""Tablas de la base de datos (SQLAlchemy).

estudiante 1──* tutoria *──1 horario *──1 docente
                   │
                   1──* prediccion
"""
from datetime import datetime
from typing import List, Optional

from sqlalchemy import ForeignKey, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db import Base

# Estados de una solicitud de tutoría (HU-03 y HU-04)
PENDIENTE = "Pendiente"
ACEPTADA = "Aceptada"
RECHAZADA = "Rechazada"
REPROGRAMADA = "Reprogramada"
CANCELADA = "Cancelada"


class Estudiante(Base):
    __tablename__ = "estudiante"

    id: Mapped[int] = mapped_column(primary_key=True)
    correo: Mapped[str] = mapped_column(String(120), unique=True)
    clave_hash: Mapped[str] = mapped_column(String(200))
    nombre: Mapped[str] = mapped_column(String(120))
    carrera: Mapped[str] = mapped_column(String(80))
    semestre: Mapped[int]
    promedio: Mapped[Optional[float]]  # promedio general 0–10 (variable del modelo)

    tutorias: Mapped[List["Tutoria"]] = relationship(back_populates="estudiante")


class Docente(Base):
    __tablename__ = "docente"

    id: Mapped[int] = mapped_column(primary_key=True)
    correo: Mapped[str] = mapped_column(String(120), unique=True)
    clave_hash: Mapped[str] = mapped_column(String(200))
    nombre: Mapped[str] = mapped_column(String(120))

    horarios: Mapped[List["Horario"]] = relationship(back_populates="docente")


class Horario(Base):
    """Bloque de tiempo que el docente publica para tutorías (HU-02)."""
    __tablename__ = "horario"

    id: Mapped[int] = mapped_column(primary_key=True)
    docente_id: Mapped[int] = mapped_column(ForeignKey("docente.id"))
    materia: Mapped[str] = mapped_column(String(80))
    inicio: Mapped[datetime]
    duracion_min: Mapped[int] = mapped_column(default=60)
    modalidad: Mapped[str] = mapped_column(String(20))  # Presencial / Virtual

    docente: Mapped[Docente] = relationship(back_populates="horarios")
    tutorias: Mapped[List["Tutoria"]] = relationship(back_populates="horario")

    @property
    def franja_horaria(self) -> str:
        if self.inicio.hour < 12:
            return "Mañana"
        if self.inicio.hour < 18:
            return "Tarde"
        return "Noche"


class Tutoria(Base):
    """Solicitud de tutoría de un estudiante sobre un horario (HU-03 a HU-05)."""
    __tablename__ = "tutoria"

    id: Mapped[int] = mapped_column(primary_key=True)
    estudiante_id: Mapped[int] = mapped_column(ForeignKey("estudiante.id"))
    horario_id: Mapped[int] = mapped_column(ForeignKey("horario.id"))
    tema: Mapped[str] = mapped_column(String(300))
    nivel_dificultad: Mapped[str] = mapped_column(String(10))  # Baja / Media / Alta
    estado: Mapped[str] = mapped_column(String(20), default=PENDIENTE)
    creada_en: Mapped[datetime] = mapped_column(default=datetime.now)
    asistio: Mapped[Optional[bool]]  # None hasta que el docente registra asistencia
    resumen: Mapped[Optional[str]] = mapped_column(Text)

    estudiante: Mapped[Estudiante] = relationship(back_populates="tutorias")
    horario: Mapped[Horario] = relationship(back_populates="tutorias")
    predicciones: Mapped[List["Prediccion"]] = relationship(
        back_populates="tutoria", order_by="Prediccion.creada_en")

    @property
    def ultima_prediccion(self) -> Optional["Prediccion"]:
        return self.predicciones[-1] if self.predicciones else None


class Prediccion(Base):
    """Probabilidad de inasistencia que calculó el modelo para una tutoría."""
    __tablename__ = "prediccion"

    id: Mapped[int] = mapped_column(primary_key=True)
    tutoria_id: Mapped[int] = mapped_column(ForeignKey("tutoria.id"))
    probabilidad: Mapped[float]
    nivel: Mapped[str] = mapped_column(String(10))  # bajo / medio / alto
    version_modelo: Mapped[str] = mapped_column(String(40))
    creada_en: Mapped[datetime] = mapped_column(default=datetime.now)

    tutoria: Mapped[Tutoria] = relationship(back_populates="predicciones")
