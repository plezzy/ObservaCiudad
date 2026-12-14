# Vistas arquitectónicas — ObservaCiudad

Estas tres vistas representan el diseño **implementado**. Las imágenes usadas en el informe se generan con Graphviz desde `diagramas/*.dot` (`dot -Tpng -Gdpi=150 archivo.dot -o archivo.png`); los bloques Mermaid se conservan como versión navegable en GitHub.

| Vista | Imagen |
|---|---|
| Descomposición | [descomposicion.png](diagramas/descomposicion.png) |
| Componentes y conectores | [componentes.png](diagramas/componentes.png) |
| Modelado | [modelado.png](diagramas/modelado.png) |

## 1. Vista de descomposición
¿Cómo se divide el sistema en responsabilidades?

```mermaid
flowchart TB
  SYS["ObservaCiudad"]
  SYS --> DOC["Documentación"]
  SYS --> API["Backend FastAPI"]
  SYS --> DB["Base de datos MySQL"]
  SYS --> TEST["Pruebas"]

  DOC --> ER["Modelos ER / lógico / físico"]
  DOC --> ARCH["Arquitectura y rúbrica"]
  DOC --> GUIDE["Guía local y Swagger"]

  API --> END["app/main.py • 21 rutas"]
  API --> AUTH["app/security.py • HTTP Basic local"]
  API --> ORM["app/models.py • ORM SQLAlchemy"]
  API --> CON["app/db.py • conexión y CALL"]

  DB --> SCHEMA["01_schema.sql • tablas, FK e índices"]
  DB --> DATA["02_datos.sql • semillas"]
  DB --> QUERY["03_vistas_consultas.sql"]
  DB --> ROUT["04_funciones, 05_triggers, 06_procedimientos"]
  DB --> ROLES["07_roles_permisos.sql"]

  TEST --> SQL["tests/test_logica_negocio.sql"]
  TEST --> HTTP["tests/test_api.py"]
  TEST --> CI["GitHub Actions • MySQL 8"]
```

**Responsabilidades:** la API recibe solicitudes, valida sus entradas y perfil HTTP, consulta por ORM o consume objetos SQL. La base garantiza integridad, reglas transaccionales y permisos. El frontend específico no existe; Swagger ofrece una interfaz de prueba, no una interfaz ciudadana de producción.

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
