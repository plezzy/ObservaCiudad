# Vistas arquitectónicas — ObservaCiudad

Estas tres vistas representan el diseño **implementado**. Las imágenes usadas en el informe se generan con Graphviz desde `diagramas/*.dot` (`dot -Tpng -Gdpi=150 archivo.dot -o archivo.png`; la de descomposición, como se indica en su sección); los bloques Mermaid se conservan como versión navegable en GitHub.

| Vista | Imagen |
|---|---|
| Descomposición | [descomposicion.png](diagramas/descomposicion.png) |
| Componentes y conectores | [componentes.png](diagramas/componentes.png) |
| Modelado | [modelado.png](diagramas/modelado.png) |

## 1. Vista de descomposición
¿Qué hace el sistema y cómo se agrupan sus funcionalidades?

![Vista de descomposición](diagramas/descomposicion.png)

Sigue las convenciones del curso: **sistema de información** (amarillo) → **módulos** (verde) → **submódulos** (rojo) → **funcionalidades** (morado). Se genera con `twopi -Tpng -Gdpi=110 diagramas/descomposicion.dot -o /tmp/arbol.png` y `python3 diagramas/componer_descomposicion.py /tmp/arbol.png diagramas/descomposicion.png`, que añade el título, las convenciones y los nombres.

Cada funcionalidad corresponde a algo implementado:

| Módulo | Submódulo | Funcionalidad | Implementación |
|---|---|---|---|
| Usuarios y acceso | Autenticación | Iniciar sesión | HTTP Basic (`security.py`) |
| | | Validar perfil | `only(...)` en cada ruta; `usuario.perfil` en procedimientos y triggers |
| | Usuarios | Listar usuarios / Consultar usuario | `GET /usuarios`, `GET /usuarios/{id}` |
| Reportes ciudadanos | Reportes | Registrar reporte / Asociar reporte a incidente | `POST /reportes` → `sp_registrar_reporte` |
| | | Listar reportes / Consultar reporte | `GET /reportes`, `GET /reportes/{id}` |
| Gestión de incidentes | Incidentes | Crear incidente | `POST /incidentes` → `sp_crear_incidente` |
| | | Listar / Consultar incidente | `GET /incidentes`, `GET /incidentes/{id}` |
| | Ciclo de vida | Cambiar estado | `POST /incidentes/{id}/estado` → `sp_cambiar_estado_incidente` |
| | | Consultar historial | `GET /incidentes/{id}/historial` |
| | Seguimiento | Registrar seguimiento | `POST /incidentes/{id}/seguimientos` → `sp_registrar_seguimiento` |
| Catálogos | Categorías | Listar / Crear / Actualizar / Eliminar | `GET`, `POST`, `PATCH`, `DELETE /categorias` |
| Indicadores | Por incidente | Contar reportes / Calcular días abierto | `fn_total_reportes_incidente`, `fn_dias_abierto_incidente` |
| | Resúmenes | Incidentes por categoría / Pendientes por zona / Incidentes con reportes | `vw_resumen_por_categoria`, `vw_pendientes_por_zona`, `vw_incidentes_con_reportes` |

Las ubicaciones, los estados y las evidencias existen en la base de datos (semillas y permisos del administrador) pero no tienen funcionalidades propias en la API; por eso no aparecen como ramas.

### Estructura del repositorio (complementaria)
La organización técnica del código (documentación, backend, base de datos y pruebas) se mantiene en [estructura-repositorio.png](diagramas/estructura-repositorio.png). No sustituye la vista de descomposición: muestra cómo está construido el sistema, no qué hace.

## 2. Vista de componentes y conectores
¿Cómo se comunican las piezas al ejecutar una operación?

```mermaid
flowchart LR
  CLIENT["Navegador / Swagger"]
  ROUTE["FastAPI • rutas HTTP"]
  SEC["HTTP Basic • perfil de demostración"]
  SA["SQLAlchemy ORM / Engine"]
  PY["PyMySQL • driver"]
  MYSQL[("MySQL 8 • observaciudad")]
  OBJ["Procedimientos, funciones, vistas"]
  TRIG["Triggers, PK, FK, CHECK"]
  TABLE["Tablas InnoDB"]

  CLIENT -->|"HTTP local, JSON"| ROUTE
  ROUTE -->|"Depends: credenciales"| SEC
  SEC -->|"principal / rol"| ROUTE
  ROUTE -->|"consultas ORM / SQL text / CALL"| SA
  SA -->|"DBAPI"| PY
  PY -->|"protocolo MySQL TCP 3306"| MYSQL
  MYSQL --> OBJ
  MYSQL --> TRIG
  MYSQL --> TABLE
  OBJ -->|"INSERT, UPDATE, SELECT"| TABLE
  TRIG -->|"validación en operaciones DML"| TABLE
```

**Conectores**: HTTP/JSON en `127.0.0.1:8000`; Python/SQLAlchemy/PyMySQL hacia `127.0.0.1:3306`; FK/triggers/procedimientos dentro del servidor MySQL. El backend usa una conexión técnica `DATABASE_URL` y roles de aplicación de demostración; las tres cuentas SQL creadas para la rúbrica están bloqueadas por defecto.

## 3. Vista de modelado
Aquí se expresa el recorrido de una operación de negocio representativa y cómo los datos cambian de forma coordinada.

```mermaid
sequenceDiagram
    autonumber
    actor Moderador
    participant Swagger
    participant FastAPI
    participant SQLAlchemy
    participant MySQL
    participant Incidente
    participant Historial

    Moderador->>Swagger: Solicita cambiar estado
    Swagger->>FastAPI: POST /incidentes/{id}/estado + Basic
    FastAPI->>FastAPI: Autorizar MODERADOR/ADMINISTRADOR
    FastAPI->>SQLAlchemy: call_procedure(...)
    SQLAlchemy->>MySQL: CALL sp_cambiar_estado_incidente(...)
    MySQL->>MySQL: START TRANSACTION
    MySQL->>MySQL: Comprobar actor, estado y transición
    alt Transición válida
      MySQL->>Incidente: UPDATE estado / fecha_cierre
      MySQL->>Historial: INSERT anterior/nuevo/responsable/motivo
      MySQL->>MySQL: COMMIT
      MySQL-->>SQLAlchemy: Operación confirmada
      SQLAlchemy-->>FastAPI: Sin excepción
      FastAPI-->>Swagger: HTTP 200
    else Falla regla, FK o SQL
      MySQL->>MySQL: ROLLBACK + RESIGNAL
      MySQL-->>SQLAlchemy: Error SQL
      SQLAlchemy-->>FastAPI: Excepción
      FastAPI-->>Swagger: HTTP 400 (error genérico)
    end
```

### Mapeo de datos principales
- `usuario` 1:N `reporte`, `seguimiento`, `historial_estado`.
- `reporte` N:M `incidente` a través de `reporte_incidente`.
- `incidente` N:1 `categoria`, `ubicacion`, `estado`.
- `incidente` 1:N `historial_estado` y `seguimiento`.
- `reporte` 1:N `evidencia`.

El esquema físico editable está en `docs/04-fisico/diagramERR.mwb`; `tests/test_workbench_model.py` comprueba que coincide con `database/01_schema.sql`.

## Correspondencia con el código
| Vista | Archivos |
|---|---|
| Descomposición | `backend/app/*.py`, `database/*.sql`, `tests/`, `docs/` |
| Componentes y conectores | `backend/app/main.py`, `db.py`, `models.py`, `security.py` |
| Modelado | `sp_cambiar_estado_incidente` en `database/06_procedimientos.sql`, `historial_estado` |
