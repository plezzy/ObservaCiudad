# ObservaCiudad

Observatorio comunitario de reportes e incidentes urbanos — proyecto final de Bases de Datos, UNAL 2026-II.

> **Estado:** esquema y lógica SQL integrados; backend FastAPI + SQLAlchemy integrado y validado en CI contra MySQL 8 (7 pruebas HTTP aprobadas). Datos ficticios, no reemplaza los canales oficiales y no está diseñado para despliegue público.

## Modelo y documentación
- `docs/01-requisitos/`: problema, alcance y reglas.
- `docs/02-conceptual/`: modelo entidad-relación.
- `docs/03-logico/`: modelo relacional y normalización.
- `docs/04-fisico/`: MySQL, restricciones, índices.
- `docs/05-arquitectura/`: auditoría de rúbrica, objetos y matriz de permisos.
- `database/`: scripts SQL versionados.
- `tests/`: pruebas SQL reproducibles.

## Requisitos
MySQL **8.0.16+**, cuenta de instalación capaz de crear tablas, rutinas, triggers, vistas, roles y cuentas SQL. Para funciones almacenadas, servidores con registro binario pueden requerir configuración o permisos administrativos adicionales. No subir contraseñas a GitHub.

## Crear base de datos de prueba
Ejecutar **en este orden** desde el directorio raíz. Se recomienda un servidor local o contenedor desechable, NO una base con datos reales.

```bash
mysql -u root -p < database/01_schema.sql
mysql -u root -p < database/02_datos.sql
mysql -u root -p < database/03_vistas_consultas.sql
mysql -u root -p < database/04_funciones.sql
mysql -u root -p < database/05_triggers.sql
mysql -u root -p < database/06_procedimientos.sql
mysql -u root -p < database/07_roles_permisos.sql
mysql -u root -p < tests/test_logica_negocio.sql
```

`01_schema.sql` no destruye tablas anteriores pero al volver a ejecutarlo fallará si ya existen; `02_datos.sql` no es idempotente. Las pruebas alteran el incidente #3 y su historial; ejecutar **solo en un esquema recién creado y desechable**.

## Módulos de negocio
- Reportar: `sp_registrar_reporte` registra reporte + asociación en una misma transacción.
- Seguimiento: `sp_registrar_seguimiento` registra observaciones de un moderador.
- Estados: `sp_cambiar_estado_incidente` cambia estado y crea el registro histórico de forma atómica.
- Funciones: total de reportes y días abierto por incidente.
- Triggers: impiden altas desde usuarios inactivos y seguimiento por perfiles no autorizados.

## Roles y seguridad
`database/07_roles_permisos.sql` crea tres roles MySQL, los asigna a tres cuentas locales **bloqueadas**. Un administrador podrá asignar claves robustas y desbloquearlas de forma manual (sin versionar secretos). Los roles SQL son diferentes del perfil funcional en `usuario`. Las rutinas reciben identificadores del usuario: **no exponer la API públicamente hasta incorporar autenticación y enlazar la identidad real con estos IDs**.

## Ejecutar el backend

Consultar [Guía local para Ubuntu (Bash), MySQL Workbench y Windows](docs/GUIA_LOCAL.md). Desde la raíz del repositorio, instalar `backend/requirements.txt`, configurar las variables `DATABASE_URL` y `DEMO_*` (ejemplos en `.env.example`) y arrancar `python -m uvicorn backend.app.main:app --reload`. Probar las rutas en `http://127.0.0.1:8000/docs`. Las pruebas SQL y HTTP se ejecutan automáticamente en GitHub Actions usando MySQL 8.

Consultar también [contrato de 19 rutas HTTP](docs/06-api/endpoints.md) y [pruebas funcionales desde Swagger](docs/06-api/pruebas-swagger.md), con recorridos por rol y verificación SQL.

## Entrega académica
- [Informe final](docs/informe-final/Informe_ObservaCiudad.md) (Markdown editable, con espacios para nombres y evidencias).
- [Ocho consultas de álgebra relacional](docs/03-logico/algebra-relacional.md), correspondencia con SQL.
- [Tres vistas arquitectónicas](docs/05-arquitectura/vistas-arquitectonicas.md), diagramas Mermaid.
- [Modelo físico](docs/04-fisico/implementacion.md), [diagrama EER PNG](docs/04-fisico/diagrama%20ERR.png) y [archivo Workbench `.mwb`](docs/04-fisico/diagramERR.mwb).

## Cierre antes de entregar
- Verificar que la prueba automática de consistencia Workbench/DDL quede aprobada en GitHub Actions.
- Revisar diagramas Mermaid, convenciones de álgebra relacional del docente y anexar evidencias de Swagger/historial si se solicitan.
- El informe ya identifica a los dos integrantes y la fecha de entrega comunicada por el equipo; exportar a PDF y revisar presentación final si la entrega exige un único documento.

Consultar `docs/05-arquitectura/auditoria-rubrica.md` y `docs/05-arquitectura/roles-y-logica.md`.
