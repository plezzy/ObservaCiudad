# Ejecutar ObservaCiudad localmente (Windows + MySQL Workbench + Python)

## 1. Requisitos
- MySQL Server 8.0.16 o superior (Workbench solo es cliente visual; el servidor debe estar iniciado).
- MySQL Workbench, Python 3.11+ y Git.
- Una base desechable: los scripts de prueba modifican datos. **No usar información real**.

## 2. Clonar y preparar ambiente
En PowerShell o terminal de VS Code:

```powershell
git clone https://github.com/plezzy/ObservaCiudad.git
cd ObservaCiudad
py -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r backend/requirements.txt
```

Si PowerShell bloquea la activación, usar `.venv\Scripts\python.exe` directamente.

## 3. Crear la base desde MySQL Workbench
1. Abrir Workbench, conectar al MySQL Server local y seleccionar un usuario administrador.
2. `File > Open SQL Script` y abrir `database/01_schema.sql`.
3. Ejecutar el script completo con el botón del rayo. La primera línea crea `observaciudad` y `USE observaciudad` selecciona el esquema.
4. Repetir **en este orden** con: `02_datos.sql`, `03_vistas_consultas.sql`, `04_funciones.sql`, `05_triggers.sql`, `06_procedimientos.sql`, `07_roles_permisos.sql`.
5. Refrescar `SCHEMAS`. Verificar tablas, vistas, funciones y stored procedures.
6. Los scripts de rutinas tienen `DELIMITER`: ejecutarlos como script completo, no selección parcial.
7. Para comprobar cantidades, ejecutar:

```sql
USE observaciudad;
SELECT COUNT(*) FROM usuario;
SELECT COUNT(*) FROM incidente;
SELECT * FROM vw_incidentes_con_reportes;
SELECT fn_total_reportes_incidente(1);
SHOW GRANTS FOR 'obs_moderador'@'localhost';
```

**Atención:** al ejecutar nuevamente `01_schema.sql` sobre tablas existentes aparecerán errores. Para comenzar desde cero con datos ficticios, se puede ejecutar `DROP DATABASE observaciudad;` **únicamente tras comprobar** que no hay información que conservar.

Si el servidor rechaza `CREATE FUNCTION` por permisos o registro binario, usar una cuenta administradora local apropiada; no se recomienda modificar parámetros de seguridad de un servidor compartido para aprobar una práctica.

## 4. Variables de entorno y arranque del backend
Copiar `.env.example` a `.env` y reemplazar los valores de demostración; el archivo `.env` está excluido de GitHub. La aplicación lee las variables del proceso, **no carga `.env` automáticamente**.

Forma sencilla en PowerShell, dentro del repositorio:

```powershell
$env:DATABASE_URL = "mysql+pymysql://root:TU_CLAVE@127.0.0.1:3306/observaciudad"
$env:DEMO_CITIZEN_USERNAME = "ciudadano"
$env:DEMO_CITIZEN_PASSWORD = "cambiar-clave-ciudadano"
$env:DEMO_CITIZEN_ID = "1"
$env:DEMO_MODERATOR_USERNAME = "moderador"
$env:DEMO_MODERATOR_PASSWORD = "cambiar-clave-moderador"
$env:DEMO_MODERATOR_ID = "9"
$env:DEMO_ADMIN_USERNAME = "administrador"
$env:DEMO_ADMIN_PASSWORD = "cambiar-clave-admin"
$env:DEMO_ADMIN_ID = "10"
python -m uvicorn backend.app.main:app --reload
```

Si tu contraseña contiene `@`, `:`, `#` u otros caracteres especiales, debes codificarla como URL en DATABASE_URL (o usar una cuenta con contraseña compatible de desarrollo). No pegar credenciales reales en capturas de pantalla.

Abrir en el navegador `http://127.0.0.1:8000/docs`. En Swagger usar el botón **Authorize** con una cuenta Basic de demostración. Probar `GET /categorias`, `GET /incidentes`, `POST /reportes` y `GET /incidentes/1/total-reportes`.

## 5. Pruebas
La prueba SQL altera el incidente #3 y deja registros adicionales. Ejecutarla solo sobre un esquema recién sembrado:

```powershell
mysql -u root -p observaciudad < tests/test_logica_negocio.sql
```

El redireccionamiento `<` requiere CMD o bash, no PowerShell tradicional. En PowerShell, abrir el archivo SQL en Workbench y ejecutarlo completo, o desde CMD ejecutar:

```cmd
mysql -u root -p < tests\test_logica_negocio.sql
```

La suite HTTP se ejecuta desde la raíz con las variables anteriores y MySQL operativo:

```powershell
python -m pytest -q tests/test_api.py
```

El resultado esperado está documentado en `tests/README.md`. Las pruebas HTTP crean registros de demostración, por lo que se recomienda reiniciar el esquema antes de repetirlas.

## 6. Modelo físico Workbench
Para la rúbrica, abrir Workbench con `Database > Reverse Engineer` sobre el esquema `observaciudad`, generar un diagrama EER y guardar el modelo como `.mwb`. Este archivo editable **no está aún incluido** en el repositorio.

## 7. Errores frecuentes
- `Access denied`: contraseña de MySQL o grants SQL incorrectos.
- `Unknown database`: faltó ejecutar 01_schema.sql.
- `PROCEDURE ... does not exist`: faltó ejecutar 06_procedimientos.sql.
- `CREATE FUNCTION denied`: cuenta sin privilegios, revisar configuración del servidor.
- `ModuleNotFoundError`: instalar requirements en el mismo Python del entorno virtual.
- `401 Unauthorized`: variables Basic no coinciden con la cuenta usada.
- `422 Unprocessable Entity`: cuerpo HTTP no coincide con esquema Pydantic.

Este es un entorno académico local; no publicar el servicio en internet sin rediseñar autenticación, permisos y gestión de secretos.
