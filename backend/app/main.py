"""API de demostración ObservaCiudad: las operaciones principales consumen rutinas SQL."""
from fastapi import FastAPI, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy import select, text
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import Session
from pymysql.err import Error as MySQLError

from .db import get_db, call_procedure
from .models import Categoria, HistorialEstado, Incidente, Reporte, Usuario
from .security import Principal, get_principal, only

app = FastAPI(title="ObservaCiudad API", version="0.3.0",
              description="API académica; usar únicamente en entorno local con credenciales de demostración.")

def fail_db(exc):
    # No revelar mensajes internos, contraseñas, SQL ni identificadores privados.
    raise HTTPException(status_code=409 if isinstance(exc, IntegrityError) else 400,
                        detail="No se pudo completar la operación en la base de datos") from exc

class CategoriaIn(BaseModel):
    nombre: str = Field(min_length=1, max_length=80)
    descripcion: str | None = Field(default=None, max_length=255)

class CategoriaPatch(BaseModel):
    nombre: str | None = Field(default=None, min_length=1, max_length=80)
    descripcion: str | None = Field(default=None, max_length=255)

class ReporteIn(BaseModel):
    id_ubicacion: int = Field(gt=0)
    descripcion: str = Field(min_length=1)
    id_incidente: int = Field(gt=0)

class SeguimientoIn(BaseModel):
    observacion: str = Field(min_length=1)
    verificado: bool = False

class IncidenteIn(BaseModel):
    titulo: str = Field(min_length=1, max_length=160)
    descripcion: str = Field(min_length=1)
    id_categoria: int = Field(gt=0)
    id_ubicacion: int = Field(gt=0)
    id_reporte: int | None = Field(default=None, gt=0)

class CambioEstado(BaseModel):
    id_estado_nuevo: int = Field(gt=0)
    motivo: str = Field(min_length=1, max_length=500)

def category_dict(c):
    return {"id_categoria": c.id_categoria, "nombre": c.nombre, "descripcion": c.descripcion}

def incident_dict(i):
    return {"id_incidente": i.id_incidente, "titulo": i.titulo, "descripcion": i.descripcion,
            "id_categoria": i.id_categoria, "id_ubicacion": i.id_ubicacion,
            "id_estado": i.id_estado, "fecha_creacion": i.fecha_creacion, "fecha_cierre": i.fecha_cierre}

def report_dict(r):
    return {"id_reporte": r.id_reporte, "id_usuario": r.id_usuario,
            "id_ubicacion": r.id_ubicacion, "descripcion": r.descripcion,
            "fecha_reporte": r.fecha_reporte}

@app.get("/health")
def health():
    return {"status": "ok", "service": "observaciudad"}

@app.get("/categorias")
def listar_categorias(db: Session = Depends(get_db), _: Principal = Depends(get_principal)):
    return [category_dict(c) for c in db.scalars(select(Categoria).order_by(Categoria.id_categoria))]

@app.post("/categorias", status_code=201)
def crear_categoria(body: CategoriaIn, db: Session = Depends(get_db),
                    _: Principal = Depends(only("ADMINISTRADOR"))):
    c = Categoria(nombre=body.nombre, descripcion=body.descripcion)
    try:
        db.add(c); db.commit(); db.refresh(c)
    except SQLAlchemyError as e:
        db.rollback(); fail_db(e)
    return category_dict(c)

@app.patch("/categorias/{categoria_id}")
def actualizar_categoria(categoria_id: int, body: CategoriaPatch, db: Session = Depends(get_db),
                         _: Principal = Depends(only("ADMINISTRADOR"))):
    c = db.get(Categoria, categoria_id)
    if not c: raise HTTPException(404, "Categoría inexistente")
    for k, v in body.model_dump(exclude_unset=True).items():
        setattr(c, k, v)
    try: db.commit(); db.refresh(c)
    except SQLAlchemyError as e:
        db.rollback(); fail_db(e)
    return category_dict(c)

@app.delete("/categorias/{categoria_id}")
def eliminar_categoria(categoria_id: int, db: Session = Depends(get_db),
                       _: Principal = Depends(only("ADMINISTRADOR"))):
    c = db.get(Categoria, categoria_id)
    if not c: raise HTTPException(404, "Categoría inexistente")
    try: db.delete(c); db.commit()
    except SQLAlchemyError as e:
        db.rollback(); fail_db(e)
    return {"eliminada": categoria_id}

@app.get("/usuarios")
def listar_usuarios(db: Session = Depends(get_db), _: Principal = Depends(only("ADMINISTRADOR"))):
    return [{"id_usuario": u.id_usuario, "nombre": u.nombre, "perfil": u.perfil}
            for u in db.scalars(select(Usuario).order_by(Usuario.id_usuario))]

@app.get("/usuarios/{usuario_id}")
def consultar_usuario(usuario_id: int, db: Session = Depends(get_db),
                      p: Principal = Depends(get_principal)):
    if p.perfil != "ADMINISTRADOR" and p.usuario_id != usuario_id:
        raise HTTPException(403, "Sin permiso")
    u = db.get(Usuario, usuario_id)
    if not u: raise HTTPException(404, "Usuario inexistente")
    return {"id_usuario": u.id_usuario, "nombre": u.nombre, "perfil": u.perfil, "activo": u.activo}

@app.get("/incidentes")
def listar_incidentes(limite: int = Query(50, ge=1, le=100), db: Session = Depends(get_db),
                     _: Principal = Depends(get_principal)):
    return [incident_dict(i) for i in db.scalars(select(Incidente).order_by(Incidente.id_incidente).limit(limite))]

@app.get("/incidentes/{incidente_id}")
def consultar_incidente(incidente_id: int, db: Session = Depends(get_db),
                       _: Principal = Depends(get_principal)):
    i = db.get(Incidente, incidente_id)
    if not i: raise HTTPException(404, "Incidente inexistente")
    return incident_dict(i)

@app.post("/incidentes", status_code=201)
def crear_incidente(body: IncidenteIn,
                    p: Principal = Depends(only("MODERADOR", "ADMINISTRADOR"))):
    try:
        id_nuevo = call_procedure(
            "CALL sp_crear_incidente(:titulo,:descripcion,:categoria,:ubicacion,:responsable,:reporte,@obs_new_incident)",
            {"titulo": body.titulo, "descripcion": body.descripcion,
             "categoria": body.id_categoria, "ubicacion": body.id_ubicacion,
             "responsable": p.usuario_id, "reporte": body.id_reporte},
            "obs_new_incident")
    except (SQLAlchemyError, MySQLError) as e: fail_db(e)
    return {"id_incidente": id_nuevo, "resultado": "creado"}

@app.get("/incidentes/{incidente_id}/historial")
def historial_incidente(incidente_id: int, db: Session = Depends(get_db),
                        _: Principal = Depends(get_principal)):
    if not db.get(Incidente, incidente_id):
        raise HTTPException(404, "Incidente inexistente")
    stmt = (select(HistorialEstado)
            .where(HistorialEstado.id_incidente == incidente_id)
            .order_by(HistorialEstado.fecha_cambio, HistorialEstado.id_historial))
    return [{"id_historial": h.id_historial, "id_estado_anterior": h.id_estado_anterior,
             "id_estado_nuevo": h.id_estado_nuevo,
             "id_usuario_responsable": h.id_usuario_responsable,
             "fecha_cambio": h.fecha_cambio, "motivo": h.motivo}
            for h in db.scalars(stmt)]

@app.get("/reportes")
def listar_reportes(db: Session = Depends(get_db), p: Principal = Depends(get_principal)):
    stmt = select(Reporte).order_by(Reporte.id_reporte).limit(100)
    if p.perfil == "CIUDADANO":
        stmt = stmt.where(Reporte.id_usuario == p.usuario_id)
    return [report_dict(r) for r in db.scalars(stmt)]

@app.get("/reportes/{reporte_id}")
def consultar_reporte(reporte_id: int, db: Session = Depends(get_db),
                     p: Principal = Depends(get_principal)):
    r = db.get(Reporte, reporte_id)
    if not r: raise HTTPException(404, "Reporte inexistente")
    if p.perfil == "CIUDADANO" and p.usuario_id != r.id_usuario:
        raise HTTPException(403, "Sin permiso")
    return report_dict(r)

@app.post("/reportes", status_code=201)
def registrar_reporte(body: ReporteIn, p: Principal = Depends(get_principal)):
    try:
        id_nuevo = call_procedure(
            "CALL sp_registrar_reporte(:usuario,:ubicacion,:descripcion,:incidente,@obs_new_report)",
            {"usuario": p.usuario_id, "ubicacion": body.id_ubicacion,
             "descripcion": body.descripcion, "incidente": body.id_incidente},
            "obs_new_report")
    except (SQLAlchemyError, MySQLError) as e: fail_db(e)
    return {"id_reporte": id_nuevo, "resultado": "creado"}

@app.post("/incidentes/{incidente_id}/seguimientos", status_code=201)
def registrar_seguimiento(incidente_id: int, body: SeguimientoIn,
                         p: Principal = Depends(only("MODERADOR", "ADMINISTRADOR"))):
    try:
        id_nuevo = call_procedure(
            "CALL sp_registrar_seguimiento(:incidente,:usuario,:observacion,:verificado,@obs_new_followup)",
            {"incidente": incidente_id, "usuario": p.usuario_id,
             "observacion": body.observacion, "verificado": body.verificado},
            "obs_new_followup")
    except (SQLAlchemyError, MySQLError) as e: fail_db(e)
    return {"id_seguimiento": id_nuevo, "resultado": "creado"}

@app.post("/incidentes/{incidente_id}/estado")
def cambiar_estado(incidente_id: int, body: CambioEstado,
                   p: Principal = Depends(only("MODERADOR", "ADMINISTRADOR"))):
    try:
        call_procedure(
            "CALL sp_cambiar_estado_incidente(:incidente,:nuevo,:responsable,:motivo)",
            {"incidente": incidente_id, "nuevo": body.id_estado_nuevo,
             "responsable": p.usuario_id, "motivo": body.motivo})
    except (SQLAlchemyError, MySQLError) as e: fail_db(e)
    return {"id_incidente": incidente_id, "id_estado_nuevo": body.id_estado_nuevo}

@app.get("/incidentes/{incidente_id}/total-reportes")
def total_reportes(incidente_id: int, db: Session = Depends(get_db),
                   _: Principal = Depends(get_principal)):
    n = db.execute(text("SELECT fn_total_reportes_incidente(:id)"), {"id": incidente_id}).scalar_one()
    if n is None: raise HTTPException(404, "Incidente inexistente")
    return {"id_incidente": incidente_id, "total_reportes": n}

@app.get("/incidentes/{incidente_id}/dias-abierto")
def dias_abierto(incidente_id: int, db: Session = Depends(get_db),
                 _: Principal = Depends(get_principal)):
    n = db.execute(text("SELECT fn_dias_abierto_incidente(:id)"), {"id": incidente_id}).scalar_one()
    if n is None: raise HTTPException(404, "Incidente inexistente")
    return {"id_incidente": incidente_id, "dias_abierto": n}

@app.get("/indicadores/categorias")
def indicadores_categorias(db: Session = Depends(get_db), _: Principal = Depends(get_principal)):
    return [dict(x) for x in db.execute(text("SELECT * FROM vw_resumen_por_categoria")).mappings()]

@app.get("/indicadores/pendientes")
def indicadores_pendientes(db: Session = Depends(get_db), _: Principal = Depends(get_principal)):
    return [dict(x) for x in db.execute(text("SELECT * FROM vw_pendientes_por_zona")).mappings()]

@app.get("/indicadores/reportes")
def indicadores_reportes(db: Session = Depends(get_db), _: Principal = Depends(get_principal)):
    return [dict(x) for x in db.execute(text("SELECT * FROM vw_incidentes_con_reportes")).mappings()]
