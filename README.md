# ObservaCiudad

Observatorio comunitario de reportes e incidentes urbanos — proyecto final de Bases de Datos, UNAL 2026-II.

> **Estado:** versión de entrega. 10 tablas, 3 vistas, 3 índices, 4 procedimientos, 2 funciones, 2 triggers, 3 roles y 21 rutas HTTP (FastAPI + SQLAlchemy), probado sobre MySQL 8 (suite SQL, 10 pruebas HTTP y matriz de roles). Datos ficticios: no reemplaza los canales oficiales y no está diseñado para despliegue público.

## Modelo y documentación
- `docs/01-requisitos/`: problema, alcance y reglas.
- `docs/02-conceptual/`: modelo conceptual en pata de cuervo ([imagen](docs/02-conceptual/modelo-conceptual.png)).
- `docs/03-logico/`: modelo lógico relacional ([imagen](docs/03-logico/modelo-logico.png)), normalización y álgebra relacional.
- `docs/04-fisico/`: modelo físico en Workbench, restricciones e índices, y la [evolución de los tres modelos](docs/04-fisico/evolucion-modelo.png).
- `docs/05-arquitectura/`: auditoría de rúbrica, objetos y matriz de permisos.
- `database/`: scripts SQL versionados.
- `tests/`: pruebas SQL reproducibles.

## Requisitos
MySQL **8.0.16+**, cuenta de instalación capaz de crear tablas, rutinas, triggers, vistas, roles y cuentas SQL. Para funciones almacenadas, servidores con registro binario pueden requerir configuración o permisos administrativos adicionales. No subir contraseñas a GitHub.

## Crear base de datos de prueba
Opción rápida (Ubuntu o Git Bash): **reinstala todo desde cero** con un solo comando. Borra la base `observaciudad` existente, así que úsalo solo en un servidor local.

```bash
bash database/instalar.sh            # 00_reset + 01..07
bash database/instalar.sh --pruebas  # además ejecuta la suite SQL
```

Opción manual, **en este orden** desde el directorio raíz (por ejemplo desde Workbench, abriendo cada script):

```bash
mysql -u root -p < database/00_reset.sql   # opcional: borra la base y las cuentas del proyecto
mysql -u root -p < database/01_schema.sql
mysql -u root -p < database/02_datos.sql
mysql -u root -p < database/03_vistas_consultas.sql
mysql -u root -p < database/04_funciones.sql
mysql -u root -p < database/05_triggers.sql
mysql -u root -p < database/06_procedimientos.sql
mysql -u root -p < database/07_roles_permisos.sql
mysql -u root -p < tests/test_logica_negocio.sql
```

`01_schema.sql` falla si las tablas ya existen y `02_datos.sql` no es idempotente: para repetir la instalación ejecutar antes `00_reset.sql`. Las pruebas alteran datos de la semilla; ejecutarlas **solo en un esquema recién creado y desechable**.

Demostración paso a paso para la sustentación en MySQL Workbench: `database/demo_sustentacion.sql` (ejecutar por bloques con Ctrl+Shift+Enter; algunos bloques fallan a propósito para mostrar triggers y ROLLBACK).

Prueba de la matriz de roles (desbloquea temporalmente las tres cuentas y las vuelve a bloquear): `MYSQL_PWD=<clave_root> bash tests/test_roles_permisos.sh`.

## Módulos de negocio
- Reportar: `sp_registrar_reporte` registra reporte + asociación en una misma transacción.
- Incidentes: `sp_crear_incidente` crea el incidente en PENDIENTE, su primer historial y la asociación opcional con un reporte, en una transacción.
- Seguimiento: `sp_registrar_seguimiento` registra observaciones de un moderador.
- Estados: `sp_cambiar_estado_incidente` cambia estado y crea el registro histórico de forma atómica.
- Funciones: total de reportes y días abierto por incidente.
- Triggers: impiden altas desde usuarios inactivos y seguimiento por perfiles no autorizados.

## Roles y seguridad
`database/07_roles_permisos.sql` crea tres roles MySQL, los asigna a tres cuentas locales **bloqueadas**. Un administrador podrá asignar claves robustas y desbloquearlas de forma manual (sin versionar secretos). Los roles SQL son diferentes del perfil funcional en `usuario`. Las rutinas reciben identificadores del usuario: **no exponer la API públicamente hasta incorporar autenticación y enlazar la identidad real con estos IDs**.

## Ejecutar el backend

Consultar [Guía local para Ubuntu (Bash), MySQL Workbench y Windows](docs/GUIA_LOCAL.md). Desde la raíz del repositorio, instalar `backend/requirements.txt`, configurar las variables `DATABASE_URL` y `DEMO_*` (ejemplos en `.env.example`) y arrancar `python -m uvicorn backend.app.main:app --reload`. Probar las rutas en `http://127.0.0.1:8000/docs`. Las pruebas SQL y HTTP se ejecutan automáticamente en GitHub Actions usando MySQL 8.

Consultar también [contrato de 21 rutas HTTP](docs/06-api/endpoints.md) y [pruebas funcionales desde Swagger](docs/06-api/pruebas-swagger.md), con recorridos por rol y verificación SQL.

## Entrega académica
- **Informe final:** [PDF](docs/informe-final/Informe_ObservaCiudad.pdf), [Word editable](docs/informe-final/Informe_ObservaCiudad.docx) y [Markdown](docs/informe-final/Informe_ObservaCiudad.md), con las 9 secciones de la rúbrica.
- [Ocho consultas de álgebra relacional](docs/03-logico/algebra-relacional.md), correspondencia con SQL.
- [Tres vistas arquitectónicas](docs/05-arquitectura/vistas-arquitectonicas.md), imágenes PNG generadas desde `docs/05-arquitectura/diagramas/*.dot`.
- [Modelo físico](docs/04-fisico/implementacion.md), [diagrama EER PNG](docs/04-fisico/diagrama-ERR.png) y [archivo Workbench `.mwb`](docs/04-fisico/diagramERR.mwb).

## Evidencias
Capturas de Swagger de las operaciones principales en `docs/evidencias/` (anexo C del informe).

Consultar `docs/05-arquitectura/auditoria-rubrica.md` y `docs/05-arquitectura/roles-y-logica.md`.
