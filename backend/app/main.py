"""API REST del SIAT (FastAPI).

Correr:  uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
Docs:    http://localhost:8000/docs

La base de datos (SQLite por defecto) se crea y se llena con datos de prueba
la primera vez que arranca. Ver app/db.py para usar PostgreSQL.
"""
import time
from contextlib import asynccontextmanager
from datetime import datetime, timedelta
from typing import List, Literal, Optional

import pandas as pd
from fastapi import Depends, FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy import select
from sqlalchemy.orm import Session

from . import ia
from .claves import verificar
from .db import obtener_sesion
from .esquemas import (AsistenciaEntrada, CambioEstadoEntrada, Cita, ErrorHorarioOcupado,
                       HorarioEntrada, HorarioSalida, LoginEntrada, PrediccionSalida,
                       SolicitudEntrada, TutoriaDocente, TutoriaEstudiante, Usuario)
from .semilla import cargar_si_vacia
from .tablas import (ACEPTADA, CANCELADA, PENDIENTE, RECHAZADA, REPROGRAMADA, Docente,
                     Estudiante, Horario, Tutoria)

# Reglas de negocio de HU-03 (SRS)
ANTICIPACION_MIN = timedelta(hours=2)
ANTICIPACION_MAX = timedelta(days=30)
MAX_PENDIENTES = 3
DOMINIO = "@uide.edu.ec"
ESTADOS_ACTIVOS = (PENDIENTE, ACEPTADA, REPROGRAMADA)


@asynccontextmanager
async def al_iniciar(_app: FastAPI):
    cargar_si_vacia()
    yield


app = FastAPI(title="SIAT API", version="0.2.0", lifespan=al_iniciar,
              description="Sistema de Tutorías Académicas · UIDE")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

Sesion = Depends(obtener_sesion)


# ---------- Conversión de tablas a respuestas ----------
def _horario_salida(h: Horario) -> HorarioSalida:
    return HorarioSalida(
        id=h.id, docente_id=h.docente_id, docente_nombre=h.docente.nombre, materia=h.materia,
        inicio=h.inicio, duracion_min=h.duracion_min, modalidad=h.modalidad,
        franja_horaria=h.franja_horaria,
        disponible=not any(t.estado in ESTADOS_ACTIVOS for t in h.tutorias),
    )


def _datos_tutoria(t: Tutoria) -> dict:
    h = t.horario
    return dict(id=t.id, estado=t.estado, tema=t.tema, nivel_dificultad=t.nivel_dificultad,
                materia=h.materia, inicio=h.inicio, duracion_min=h.duracion_min,
                modalidad=h.modalidad, franja_horaria=h.franja_horaria,
                docente_nombre=h.docente.nombre, asistio=t.asistio)


def _vista_estudiante(t: Tutoria) -> TutoriaEstudiante:
    return TutoriaEstudiante(**_datos_tutoria(t))


def _vista_docente(t: Tutoria) -> TutoriaDocente:
    return TutoriaDocente(**_datos_tutoria(t), estudiante_id=t.estudiante_id,
                          estudiante_nombre=t.estudiante.nombre, carrera=t.estudiante.carrera,
                          resumen=t.resumen, riesgo=t.ultima_prediccion)


def _tutoria_o_404(sesion: Session, tutoria_id: int) -> Tutoria:
    t = sesion.get(Tutoria, tutoria_id)
    if t is None:
        raise HTTPException(404, "Tutoría no encontrada")
    return t


def _horario_disponible(h: Horario) -> bool:
    return not any(t.estado in ESTADOS_ACTIVOS for t in h.tutorias)


# ---------- General ----------
@app.get("/salud", tags=["general"])
def salud():
    return {"estado": "ok", "modelo_cargado": ia.modelo_cargado(),
            "version_modelo": ia.version_modelo()}


# ---------- HU-01: Login ----------
@app.post("/auth/login", response_model=Usuario, tags=["autenticación"])
def login(datos: LoginEntrada, sesion: Session = Sesion):
    """Entrada con correo institucional y contraseña (pantalla E1 del Figma).

    Más adelante se puede reemplazar por el inicio de sesión de Microsoft de la UIDE.
    """
    correo = datos.correo.strip().lower()
    if not correo.endswith(DOMINIO):
        raise HTTPException(400, f"Usa tu correo institucional ({DOMINIO})")
    e = sesion.scalar(select(Estudiante).where(Estudiante.correo == correo))
    d = None if e else sesion.scalar(select(Docente).where(Docente.correo == correo))
    cuenta = e or d
    # Mismo mensaje si no existe o si la clave es incorrecta: no revela qué correos existen
    if cuenta is None or not verificar(datos.clave, cuenta.clave_hash):
        raise HTTPException(401, "Correo o contraseña incorrectos")
    if e:
        return Usuario(id=e.id, rol="estudiante", nombre=e.nombre, correo=e.correo,
                       carrera=e.carrera, semestre=e.semestre)
    return Usuario(id=d.id, rol="docente", nombre=d.nombre, correo=d.correo)


# ---------- HU-02: Horarios ----------
@app.get("/horarios", response_model=List[HorarioSalida], tags=["horarios"])
def listar_horarios(materia: Optional[str] = None, docente_id: Optional[int] = None,
                    solo_disponibles: bool = True, sesion: Session = Sesion):
    """Horarios futuros publicados por los docentes."""
    consulta = select(Horario).where(Horario.inicio > datetime.now() + ANTICIPACION_MIN)
    if materia:
        consulta = consulta.where(Horario.materia == materia)
    if docente_id:
        consulta = consulta.where(Horario.docente_id == docente_id)
    horarios = sesion.scalars(consulta.order_by(Horario.inicio)).all()
    if solo_disponibles:
        horarios = [h for h in horarios if _horario_disponible(h)]
    return [_horario_salida(h) for h in horarios]


@app.post("/horarios", response_model=HorarioSalida, status_code=201, tags=["horarios"])
def publicar_horario(datos: HorarioEntrada, sesion: Session = Sesion):
    """El docente publica un bloque de tutoría."""
    if sesion.get(Docente, datos.docente_id) is None:
        raise HTTPException(404, "Docente no encontrado")
    if datos.inicio <= datetime.now():
        raise HTTPException(400, "El horario debe ser en el futuro")
    h = Horario(**datos.model_dump())
    sesion.add(h)
    sesion.commit()
    sesion.refresh(h)
    return _horario_salida(h)


# ---------- HU-03: Solicitar tutoría ----------
@app.post("/tutorias", response_model=TutoriaEstudiante, status_code=201, tags=["tutorías"],
          responses={409: {"model": ErrorHorarioOcupado}})
def solicitar_tutoria(datos: SolicitudEntrada, sesion: Session = Sesion):
    """El estudiante solicita una tutoría; queda **Pendiente** en la agenda del docente."""
    e = sesion.get(Estudiante, datos.estudiante_id)
    h = sesion.get(Horario, datos.horario_id)
    if e is None or h is None:
        raise HTTPException(404, "Estudiante u horario no encontrado")

    ahora = datetime.now()
    if not (ANTICIPACION_MIN <= h.inicio - ahora <= ANTICIPACION_MAX):
        raise HTTPException(400, "Solo se puede pedir con 2 horas a 30 días de anticipación")

    pendientes = [t for t in e.tutorias if t.estado == PENDIENTE]
    if len(pendientes) >= MAX_PENDIENTES:
        raise HTTPException(400, f"Ya tienes {MAX_PENDIENTES} solicitudes pendientes")

    if not _horario_disponible(h):
        alternativas = sesion.scalars(
            select(Horario).where(Horario.materia == h.materia,
                                  Horario.inicio > ahora + ANTICIPACION_MIN,
                                  Horario.id != h.id).order_by(Horario.inicio)).all()
        alternativas = [_horario_salida(a) for a in alternativas if _horario_disponible(a)][:3]
        return JSONResponse(status_code=409, content=ErrorHorarioOcupado(
            detalle="Horario no disponible", alternativas=alternativas).model_dump(mode="json"))

    t = Tutoria(estudiante=e, horario=h, tema=datos.tema.strip(),
                nivel_dificultad=datos.nivel_dificultad, estado=PENDIENTE, creada_en=ahora)
    sesion.add(t)
    sesion.commit()
    return _vista_estudiante(t)


@app.get("/estudiantes/{estudiante_id}/tutorias", response_model=List[TutoriaEstudiante],
         tags=["tutorías"])
def tutorias_del_estudiante(
    estudiante_id: int,
    escenario: Optional[Literal["normal", "vacio", "error", "lento"]] = Query(
        default=None, description="Solo para demos: fuerza los estados de la pantalla"),
    sesion: Session = Sesion,
):
    """Tutorías del estudiante (app móvil). No incluye el riesgo de inasistencia."""
    if escenario == "lento":
        time.sleep(3)
    if escenario == "error":
        raise HTTPException(500, "Error simulado del servidor")
    if escenario == "vacio":
        return []
    if sesion.get(Estudiante, estudiante_id) is None:
        raise HTTPException(404, "Estudiante no encontrado")
    tutorias = sesion.scalars(
        select(Tutoria).join(Horario).where(Tutoria.estudiante_id == estudiante_id)
        .order_by(Horario.inicio.desc())).all()
    return [_vista_estudiante(t) for t in tutorias]


@app.patch("/tutorias/{tutoria_id}/cancelar", response_model=TutoriaEstudiante, tags=["tutorías"])
def cancelar_tutoria(tutoria_id: int, sesion: Session = Sesion):
    """El estudiante cancela una solicitud pendiente o aceptada."""
    t = _tutoria_o_404(sesion, tutoria_id)
    if t.estado not in ESTADOS_ACTIVOS or t.horario.inicio <= datetime.now():
        raise HTTPException(400, "Esta tutoría ya no se puede cancelar")
    t.estado = CANCELADA
    sesion.commit()
    return _vista_estudiante(t)


# ---------- HU-04: Agenda del docente y decisión ----------
@app.get("/docentes/{docente_id}/agenda", response_model=List[TutoriaDocente], tags=["docente"])
def agenda_del_docente(docente_id: int, desde: Optional[datetime] = None,
                       estado: Optional[str] = None, sesion: Session = Sesion):
    """Tutorías del docente (web), con el riesgo de inasistencia que calculó la IA."""
    if sesion.get(Docente, docente_id) is None:
        raise HTTPException(404, "Docente no encontrado")
    consulta = select(Tutoria).join(Horario).where(Horario.docente_id == docente_id)
    if desde:
        consulta = consulta.where(Horario.inicio >= desde)
    if estado:
        consulta = consulta.where(Tutoria.estado == estado)
    tutorias = sesion.scalars(consulta.order_by(Horario.inicio)).all()
    return [_vista_docente(t) for t in tutorias]


@app.patch("/tutorias/{tutoria_id}/estado", response_model=TutoriaDocente, tags=["docente"])
def cambiar_estado(tutoria_id: int, datos: CambioEstadoEntrada, sesion: Session = Sesion):
    """El docente acepta, rechaza o reprograma.

    Al **aceptar** o **reprogramar**, el backend llama al modelo de IA y guarda
    la probabilidad de inasistencia en la tabla `prediccion`.
    """
    t = _tutoria_o_404(sesion, tutoria_id)
    if t.estado not in ESTADOS_ACTIVOS:
        raise HTTPException(400, f"No se puede cambiar una tutoría {t.estado.lower()}")

    if datos.estado == REPROGRAMADA:
        nuevo = sesion.get(Horario, datos.nuevo_horario_id) if datos.nuevo_horario_id else None
        if nuevo is None:
            raise HTTPException(400, "Para reprogramar indica un nuevo_horario_id válido")
        if nuevo.docente_id != t.horario.docente_id or not _horario_disponible(nuevo):
            raise HTTPException(400, "El nuevo horario no es tuyo o ya está ocupado")
        t.horario = nuevo

    t.estado = datos.estado
    sesion.flush()
    if datos.estado in (ACEPTADA, REPROGRAMADA):
        ia.predecir_y_guardar(sesion, t)
    sesion.commit()
    sesion.refresh(t)
    return _vista_docente(t)


# ---------- HU-05: Asistencia ----------
@app.patch("/tutorias/{tutoria_id}/asistencia", response_model=TutoriaDocente, tags=["docente"])
def registrar_asistencia(tutoria_id: int, datos: AsistenciaEntrada, sesion: Session = Sesion):
    """El docente registra si el estudiante asistió y un resumen.

    Este dato real es el que servirá para reentrenar el modelo.
    """
    t = _tutoria_o_404(sesion, tutoria_id)
    if t.estado not in (ACEPTADA, REPROGRAMADA):
        raise HTTPException(400, "Solo se registra asistencia de tutorías aceptadas")
    if t.horario.inicio > datetime.now():
        raise HTTPException(400, "La tutoría todavía no ocurre")
    t.asistio = datos.asistio
    t.resumen = datos.resumen
    sesion.commit()
    return _vista_docente(t)


# ---------- IA ----------
@app.post("/prediccion", response_model=PrediccionSalida, tags=["ia"])
def prediccion(cita: Cita):
    """Probabilidad de que el estudiante NO asista a una cita (prueba manual del modelo)."""
    if not ia.modelo_cargado():
        raise HTTPException(503, "Modelo no entrenado: corre `python modelo/entrenar.py`")
    p = ia.predecir_filas(pd.DataFrame([cita.model_dump()]))[0]
    return {"probabilidad_inasistencia": p, "nivel": ia.nivel_de_riesgo(p)}
