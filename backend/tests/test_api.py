"""Pruebas de la API del SIAT.

Correr desde la carpeta backend:  pytest -q
Usan una base SQLite temporal, así que no tocan siat.db.
"""
import os
import tempfile
from datetime import datetime, timedelta

os.environ["DATABASE_URL"] = f"sqlite:///{tempfile.mkdtemp()}/prueba.db"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.main import app  # noqa: E402


@pytest.fixture(scope="module")
def api():
    with TestClient(app) as cliente:  # el "with" dispara la carga de datos de prueba
        yield cliente


def _login(api, correo):
    r = api.post("/auth/login", json={"correo": correo, "clave": "siat2026"})
    assert r.status_code == 200, r.text
    return r.json()


def test_salud_con_modelo(api):
    r = api.get("/salud").json()
    assert r["estado"] == "ok"
    assert r["modelo_cargado"] is True


def test_login_estudiante_y_docente(api):
    assert _login(api, "estudiante01@uide.edu.ec")["rol"] == "estudiante"
    assert _login(api, "DOCENTE01@uide.edu.ec")["rol"] == "docente"


def test_login_rechaza_correo_externo(api):
    r = api.post("/auth/login", json={"correo": "alguien@gmail.com", "clave": "x"})
    assert r.status_code == 400


def test_login_rechaza_clave_incorrecta(api):
    r = api.post("/auth/login", json={"correo": "estudiante01@uide.edu.ec", "clave": "mala"})
    assert r.status_code == 401
    r = api.post("/auth/login", json={"correo": "noexiste@uide.edu.ec", "clave": "siat2026"})
    assert r.status_code == 401


def test_estudiante_no_ve_el_riesgo(api):
    est = _login(api, "estudiante01@uide.edu.ec")
    tutorias = api.get(f"/estudiantes/{est['id']}/tutorias").json()
    assert len(tutorias) >= 4
    assert all("riesgo" not in t for t in tutorias)


def test_escenarios_de_demo(api):
    assert api.get("/estudiantes/1/tutorias?escenario=vacio").json() == []
    assert api.get("/estudiantes/1/tutorias?escenario=error").status_code == 500


def test_flujo_completo_solicitar_aceptar_con_prediccion(api):
    est = _login(api, "estudiante06@uide.edu.ec")
    doc = _login(api, "docente02@uide.edu.ec")

    horarios = api.get(f"/horarios?docente_id={doc['id']}").json()
    assert horarios, "el docente debería tener horarios libres"
    horario = horarios[0]

    # HU-03: solicitar
    r = api.post("/tutorias", json={"estudiante_id": est["id"], "horario_id": horario["id"],
                                    "tema": "Repaso de listas enlazadas",
                                    "nivel_dificultad": "Alta"})
    assert r.status_code == 201, r.text
    tutoria = r.json()
    assert tutoria["estado"] == "Pendiente"

    # Mismo horario otra vez → ocupado, con alternativas
    r = api.post("/tutorias", json={"estudiante_id": 2, "horario_id": horario["id"],
                                    "tema": "Otra duda"})
    assert r.status_code == 409
    assert r.json()["detalle"] == "Horario no disponible"
    assert len(r.json()["alternativas"]) <= 3

    # HU-04: aceptar → la IA calcula el riesgo
    r = api.patch(f"/tutorias/{tutoria['id']}/estado", json={"estado": "Aceptada"})
    assert r.status_code == 200, r.text
    riesgo = r.json()["riesgo"]
    assert 0 <= riesgo["probabilidad"] <= 1
    assert riesgo["nivel"] in ("bajo", "medio", "alto")

    # El docente lo ve en su agenda
    agenda = api.get(f"/docentes/{doc['id']}/agenda").json()
    assert any(t["id"] == tutoria["id"] and t["riesgo"] for t in agenda)

    # HU-05: aún no ocurre → no se puede registrar asistencia
    r = api.patch(f"/tutorias/{tutoria['id']}/asistencia", json={"asistio": True})
    assert r.status_code == 400


def test_reglas_de_anticipacion(api):
    doc = _login(api, "docente01@uide.edu.ec")
    lejos = (datetime.now() + timedelta(days=45)).replace(microsecond=0).isoformat()
    r = api.post("/horarios", json={"docente_id": doc["id"], "materia": "Estadística",
                                    "inicio": lejos, "modalidad": "Virtual"})
    assert r.status_code == 201
    r = api.post("/tutorias", json={"estudiante_id": 1, "horario_id": r.json()["id"],
                                    "tema": "Muy anticipada"})
    assert r.status_code == 400


def test_tema_maximo_300_caracteres(api):
    r = api.post("/tutorias", json={"estudiante_id": 1, "horario_id": 1, "tema": "x" * 301})
    assert r.status_code == 422


def test_prediccion_manual(api):
    r = api.post("/prediccion", json={
        "fecha_tutoria": "2026-12-03", "carrera": "Psicología", "semestre": 2,
        "materia": "Psicometría", "modalidad": "Presencial", "franja_horaria": "Noche",
        "nivel_dificultad": "Alta", "anticipacion_horas": 48, "duracion_min": 60,
        "longitud_tema": 80, "tutorias_previas": 0, "promedio_previo": 6.5})
    assert r.status_code == 200
    assert 0 <= r.json()["probabilidad_inasistencia"] <= 1
