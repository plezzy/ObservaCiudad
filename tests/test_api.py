"""Pruebas HTTP sobre MySQL desechable sembrado en la CI.

Ejecutar SOLO tras 01..07 scripts y test_logica_negocio.sql.
"""
import os
from fastapi.testclient import TestClient
from backend.app.main import app

client = TestClient(app)

def basic(kind):
    p = {"citizen": "DEMO_CITIZEN", "moderator": "DEMO_MODERATOR",
         "admin": "DEMO_ADMIN"}[kind]
    return (os.environ[p + "_USERNAME"], os.environ[p + "_PASSWORD"])

def test_health():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"

def test_requires_login():
    response = client.get("/incidentes")
    assert response.status_code == 401

def test_read_incidents_categories_and_functions():
    a = basic("citizen")
    r = client.get("/incidentes", auth=a)
    assert r.status_code == 200, r.text
    assert len(r.json()) >= 10
    assert client.get("/categorias", auth=a).status_code == 200
    r = client.get("/incidentes/1/total-reportes", auth=a)
    assert r.status_code == 200 and r.json()["total_reportes"] == 2
    assert client.get("/incidentes/1/dias-abierto", auth=a).status_code == 200
    assert client.get("/indicadores/categorias", auth=a).status_code == 200
    assert client.get("/indicadores/pendientes", auth=a).status_code == 200
    assert client.get("/indicadores/reportes", auth=a).status_code == 200

def test_citizen_can_create_report_but_not_followup():
    a = basic("citizen")
    r = client.post("/reportes", auth=a, json={
        "id_ubicacion": 1, "descripcion": "Prueba de API de demostración",
        "id_incidente": 1})
    assert r.status_code == 201, r.text
    rid = r.json()["id_reporte"]
    assert rid > 0
    own = client.get(f"/reportes/{rid}", auth=a)
    assert own.status_code == 200 and own.json()["id_usuario"] == 1
    r = client.post("/incidentes/1/seguimientos", auth=a,
                    json={"observacion": "No autorizado", "verificado": False})
    assert r.status_code == 403

def test_moderator_can_followup():
    a = basic("moderator")
    r = client.post("/incidentes/1/seguimientos", auth=a,
                    json={"observacion": "Revisión de API", "verificado": True})
    assert r.status_code == 201, r.text
    assert r.json()["id_seguimiento"] > 0

def test_admin_category_crud():
    a = basic("admin")
    r = client.post("/categorias", auth=a,
                    json={"nombre": "Categoria de prueba API", "descripcion": "Temporal"})
    assert r.status_code == 201, r.text
    cid = r.json()["id_categoria"]
    r = client.patch(f"/categorias/{cid}", auth=a,
                     json={"nombre": "Categoria temporal editada"})
    assert r.status_code == 200 and r.json()["nombre"] == "Categoria temporal editada"
    r = client.delete(f"/categorias/{cid}", auth=a)
    assert r.status_code == 200
    assert client.get("/usuarios", auth=a).status_code == 200

def test_citizen_cannot_modify_catalog():
    r = client.post("/categorias", auth=basic("citizen"),
                    json={"nombre": "No permitido"})
    assert r.status_code == 403

def test_moderator_creates_incident_with_history():
    a = basic("moderator")
    r = client.post("/incidentes", auth=a, json={
        "titulo": "Sumidero tapado", "descripcion": "Encharcamiento por API",
        "id_categoria": 1, "id_ubicacion": 2, "id_reporte": 3})
    assert r.status_code == 201, r.text
    iid = r.json()["id_incidente"]
    assert iid > 0
    h = client.get(f"/incidentes/{iid}/historial", auth=basic("citizen"))
    assert h.status_code == 200
    rows = h.json()
    assert len(rows) == 1 and rows[0]["id_estado_anterior"] is None
    assert client.get(f"/incidentes/{iid}/total-reportes", auth=a).json()["total_reportes"] == 1

def test_incident_creation_rules():
    r = client.post("/incidentes", auth=basic("citizen"), json={
        "titulo": "x", "descripcion": "x", "id_categoria": 1, "id_ubicacion": 1})
    assert r.status_code == 403
    r = client.post("/incidentes", auth=basic("moderator"), json={
        "titulo": "x", "descripcion": "x", "id_categoria": 1, "id_ubicacion": 1,
        "id_reporte": 999999})
    assert r.status_code in (400, 409)
    assert client.get("/incidentes/999999/historial", auth=basic("admin")).status_code == 404

def test_seeded_history_is_ordered():
    rows = client.get("/incidentes/5/historial", auth=basic("citizen")).json()
    assert [x["id_estado_nuevo"] for x in rows] == [1, 2, 3]
