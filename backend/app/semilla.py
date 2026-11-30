"""Datos de prueba para el SIAT.

Se cargan solos la primera vez que arranca el backend (si la base está vacía).
Para empezar de cero:

    python -m app.semilla --reiniciar

Todos los nombres y correos son ficticios (LOPDP).
Contraseña de todos los usuarios de prueba: siat2026
"""
import argparse
from datetime import datetime, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from . import ia
from .claves import generar_hash
from .db import Base, SesionLocal, engine
from .tablas import (ACEPTADA, PENDIENTE, RECHAZADA, REPROGRAMADA, Docente, Estudiante,
                     Horario, Tutoria)

DOCENTES = [
    ("docente01@uide.edu.ec", "Ing. Andrea Paredes", ["Estadística", "Cálculo"]),
    ("docente02@uide.edu.ec", "Ing. Carlos Jaramillo", ["Programación I", "Estructuras de Datos", "Base de Datos"]),
    ("docente03@uide.edu.ec", "Dra. Lucía Ordóñez", ["Anatomía", "Bioquímica"]),
    ("docente04@uide.edu.ec", "Econ. Diego Castillo", ["Microeconomía", "Contabilidad"]),
]

ESTUDIANTES = [
    ("estudiante01@uide.edu.ec", "Estudiante Uno", "Ingeniería de Software", 5, 7.4),
    ("estudiante02@uide.edu.ec", "Estudiante Dos", "Ingeniería de Software", 3, 6.1),
    ("estudiante03@uide.edu.ec", "Estudiante Tres", "Administración", 4, 8.2),
    ("estudiante04@uide.edu.ec", "Estudiante Cuatro", "Medicina", 6, 7.9),
    ("estudiante05@uide.edu.ec", "Estudiante Cinco", "Psicología", 2, 6.8),
    ("estudiante06@uide.edu.ec", "Estudiante Seis", "Ingeniería de Software", 8, 8.7),
]

CLAVE_DEMO = "siat2026"

HORAS = [(10, "Presencial"), (16, "Virtual"), (19, "Presencial")]


def _crear_horarios(sesion: Session, docentes, hoy: datetime) -> None:
    """Horarios de 10 días atrás a 14 días adelante, en días laborables."""
    for d in range(-10, 15):
        dia = hoy + timedelta(days=d)
        if dia.weekday() >= 5:
            continue
        for i, docente in enumerate(docentes):
            materias = DOCENTES[i][2]
            for j, (hora, modalidad) in enumerate(HORAS[:2] if i % 2 else HORAS[::2]):
                sesion.add(Horario(
                    docente=docente,
                    materia=materias[(d + j) % len(materias)],
                    inicio=dia.replace(hour=hora, minute=0, second=0, microsecond=0),
                    duracion_min=60,
                    modalidad=modalidad,
                ))


def _horario(sesion: Session, docente_id: int, materia: str, dias: int, hoy: datetime) -> Horario:
    """Primer horario libre del docente para esa materia a partir de `dias` desde hoy."""
    desde = (hoy + timedelta(days=dias)).replace(hour=0, minute=0)
    candidatos = sesion.scalars(
        select(Horario).where(Horario.docente_id == docente_id, Horario.materia == materia,
                              Horario.inicio >= desde).order_by(Horario.inicio)).all()
    for h in candidatos:
        if not h.tutorias:
            return h
    raise ValueError(f"No hay horario libre de {materia} desde el día {dias}")


def cargar(sesion: Session) -> None:
    hoy = datetime.now()
    clave = generar_hash(CLAVE_DEMO)
    docentes = [Docente(correo=c, nombre=n, clave_hash=clave) for c, n, _ in DOCENTES]
    estudiantes = [Estudiante(correo=c, nombre=n, carrera=ca, semestre=s, promedio=p,
                              clave_hash=clave)
                   for c, n, ca, s, p in ESTUDIANTES]
    sesion.add_all(docentes + estudiantes)
    sesion.flush()
    _crear_horarios(sesion, docentes, hoy)
    sesion.flush()

    # (estudiante, docente, materia, días desde hoy, estado, asistió, tema, dificultad)
    plan = [
        (0, 1, "Programación I", -8, ACEPTADA, True, "Recursividad y ejercicios de la prueba 2", "Media"),
        (0, 0, "Estadística", -5, ACEPTADA, False, "Distribución normal", "Alta"),
        (0, 1, "Estructuras de Datos", 2, PENDIENTE, None, "Árboles binarios de búsqueda", "Alta"),
        (0, 0, "Estadística", 3, ACEPTADA, None, "Pruebas de hipótesis para el proyecto", "Alta"),
        (0, 1, "Base de Datos", 6, RECHAZADA, None, "Normalización hasta 3FN", "Media"),
        (1, 1, "Programación I", 1, ACEPTADA, None, "Ciclos y arreglos", "Alta"),
        (1, 0, "Cálculo", 4, PENDIENTE, None, "Derivadas implícitas", "Alta"),
        (2, 3, "Contabilidad", 2, ACEPTADA, None, "Estados financieros", "Media"),
        (3, 2, "Anatomía", 1, REPROGRAMADA, None, "Sistema nervioso periférico", "Media"),
        (4, 0, "Estadística", 2, ACEPTADA, None, "Correlación y regresión", "Media"),
        (5, 1, "Estructuras de Datos", 5, ACEPTADA, None, "Grafos y BFS", "Baja"),
        (5, 0, "Estadística", 7, PENDIENTE, None, "Intervalos de confianza", "Baja"),
    ]
    for est, doc, materia, dias, estado, asistio, tema, dificultad in plan:
        h = _horario(sesion, docentes[doc].id, materia, dias, hoy)
        t = Tutoria(estudiante=estudiantes[est], horario=h, tema=tema,
                    nivel_dificultad=dificultad, estado=estado, asistio=asistio,
                    creada_en=h.inicio - timedelta(hours=36 + 12 * est))
        if asistio is not None:
            t.resumen = "Se revisaron los ejercicios propuestos." if asistio else None
        sesion.add(t)
        sesion.flush()
        if estado in (ACEPTADA, REPROGRAMADA):
            ia.predecir_y_guardar(sesion, t)
    sesion.commit()


def cargar_si_vacia() -> None:
    Base.metadata.create_all(engine)
    with SesionLocal() as sesion:
        if sesion.scalar(select(Estudiante.id).limit(1)) is None:
            cargar(sesion)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Carga los datos de prueba del SIAT")
    parser.add_argument("--reiniciar", action="store_true", help="borra todo y vuelve a cargar")
    args = parser.parse_args()
    if args.reiniciar:
        Base.metadata.drop_all(engine)
    cargar_si_vacia()
    print("Datos de prueba cargados.")
