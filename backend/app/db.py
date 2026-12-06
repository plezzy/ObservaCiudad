"""Acceso al SGBD mediante SQLAlchemy (MySQL 8 + PyMySQL)."""
import os
from functools import lru_cache
from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker

@lru_cache
def get_engine():
    url = os.getenv("DATABASE_URL")
    if not url:
        raise RuntimeError("Defina DATABASE_URL en su entorno (véase .env.example)")
    return create_engine(url, pool_pre_ping=True, pool_recycle=1800)

@lru_cache
def get_session_factory():
    return sessionmaker(bind=get_engine(), expire_on_commit=False, class_=Session)

def get_db():
    with get_session_factory()() as session:
        yield session

def call_procedure(sql, parameters, output_variable=None):
    """Las rutinas de negocio administran sus propias transacciones MySQL.

    La conexion trabaja con AUTOCOMMIT para NO abrir una transaccion externa
    alrededor del START TRANSACTION/COMMIT que ocurre dentro de MySQL.
    """
    from sqlalchemy import text
    with get_engine().connect().execution_options(isolation_level="AUTOCOMMIT") as conn:
        if output_variable:
            conn.execute(text(f"SET @{output_variable} = NULL"))
        conn.execute(text(sql), parameters)
        if output_variable:
            return conn.execute(text(f"SELECT @{output_variable}")).scalar_one()
        return None
