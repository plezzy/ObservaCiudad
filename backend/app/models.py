"""Representaciones ORM de tablas del esquema físico; las reglas transaccionales viven en SQL."""
from datetime import datetime
from sqlalchemy import Boolean, DateTime, ForeignKey, Integer, String, Text, Enum
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

class Base(DeclarativeBase):
    pass

class Usuario(Base):
    __tablename__ = "usuario"
    id_usuario: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str] = mapped_column(String(120))
    correo: Mapped[str] = mapped_column(String(180))
    perfil: Mapped[str] = mapped_column(Enum("CIUDADANO", "MODERADOR", "ADMINISTRADOR"))
    activo: Mapped[bool] = mapped_column(Boolean)

class Categoria(Base):
    __tablename__ = "categoria"
    id_categoria: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str] = mapped_column(String(80))
    descripcion: Mapped[str | None] = mapped_column(String(255), nullable=True)

class Ubicacion(Base):
    __tablename__ = "ubicacion"
    id_ubicacion: Mapped[int] = mapped_column(Integer, primary_key=True)
    localidad: Mapped[str] = mapped_column(String(100))
    barrio: Mapped[str] = mapped_column(String(120))

class Estado(Base):
    __tablename__ = "estado"
    id_estado: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str] = mapped_column(String(40))

class Reporte(Base):
    __tablename__ = "reporte"
    id_reporte: Mapped[int] = mapped_column(Integer, primary_key=True)
    id_usuario: Mapped[int] = mapped_column(ForeignKey("usuario.id_usuario"))
    id_ubicacion: Mapped[int] = mapped_column(ForeignKey("ubicacion.id_ubicacion"))
    descripcion: Mapped[str] = mapped_column(Text)
    fecha_reporte: Mapped[datetime] = mapped_column(DateTime)

class Incidente(Base):
    __tablename__ = "incidente"
    id_incidente: Mapped[int] = mapped_column(Integer, primary_key=True)
    titulo: Mapped[str] = mapped_column(String(160))
    descripcion: Mapped[str] = mapped_column(Text)
    id_categoria: Mapped[int] = mapped_column(ForeignKey("categoria.id_categoria"))
    id_ubicacion: Mapped[int] = mapped_column(ForeignKey("ubicacion.id_ubicacion"))
    id_estado: Mapped[int] = mapped_column(ForeignKey("estado.id_estado"))
    fecha_creacion: Mapped[datetime] = mapped_column(DateTime)
    fecha_cierre: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

class Seguimiento(Base):
    __tablename__ = "seguimiento"
    id_seguimiento: Mapped[int] = mapped_column(Integer, primary_key=True)
    id_incidente: Mapped[int] = mapped_column(ForeignKey("incidente.id_incidente"))
    id_usuario: Mapped[int] = mapped_column(ForeignKey("usuario.id_usuario"))
    observacion: Mapped[str] = mapped_column(Text)
    verificado: Mapped[bool] = mapped_column(Boolean)

class ReporteIncidente(Base):
    __tablename__ = "reporte_incidente"
    id_reporte: Mapped[int] = mapped_column(ForeignKey("reporte.id_reporte"), primary_key=True)
    id_incidente: Mapped[int] = mapped_column(ForeignKey("incidente.id_incidente"), primary_key=True)

class HistorialEstado(Base):
    __tablename__ = "historial_estado"
    id_historial: Mapped[int] = mapped_column(Integer, primary_key=True)
    id_incidente: Mapped[int] = mapped_column(ForeignKey("incidente.id_incidente"))
    id_estado_anterior: Mapped[int | None] = mapped_column(ForeignKey("estado.id_estado"), nullable=True)
    id_estado_nuevo: Mapped[int] = mapped_column(ForeignKey("estado.id_estado"))
    id_usuario_responsable: Mapped[int] = mapped_column(ForeignKey("usuario.id_usuario"))
    fecha_cambio: Mapped[datetime] = mapped_column(DateTime)
    motivo: Mapped[str] = mapped_column(String(500))
