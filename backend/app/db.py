"""Conexión a la base de datos.

Por defecto usa SQLite (un archivo siat.db en la carpeta backend), que no
necesita instalar nada. Para PostgreSQL basta cambiar la variable de entorno:

    export DATABASE_URL=postgresql+psycopg://usuario:clave@host:5432/siat
"""
import os
from pathlib import Path

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

CARPETA_BACKEND = Path(__file__).resolve().parents[1]
DATABASE_URL = os.getenv("DATABASE_URL", f"sqlite:///{CARPETA_BACKEND / 'siat.db'}")

_es_sqlite = DATABASE_URL.startswith("sqlite")
engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False} if _es_sqlite else {},
)
SesionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


class Base(DeclarativeBase):
    pass


def obtener_sesion():
    """Dependencia de FastAPI: abre una sesión por petición y la cierra al final."""
    sesion = SesionLocal()
    try:
        yield sesion
    finally:
        sesion.close()
