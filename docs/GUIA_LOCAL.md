# Ejecutar ObservaCiudad localmente (Windows o Ubuntu + MySQL + Python)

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

**Atención:** al ejecutar nuevamente `01_schema.sql` sobre tablas existentes aparecerán errores. Para comenzar desde cero, abrir y ejecutar primero `database/00_reset.sql` (borra la base y las cuentas del proyecto) **únicamente tras comprobar** que no hay información que conservar. En Ubuntu o Git Bash, `bash database/instalar.sh` hace el reinicio y la instalación completa.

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


---

# Ubuntu (terminal Bash, incluyendo WSL Ubuntu)

Esta sección permite instalar, ejecutar y probar ObservaCiudad **sin MySQL Workbench**. Workbench es opcional, pero el artefacto EER editable `.mwb` sigue pendiente para la entrega académica.

## U1. Instalar dependencias y arrancar MySQL

En Ubuntu/Debian, desde tu terminal:

```bash
sudo apt update
sudo apt install -y git mysql-server mysql-client python3 python3-venv python3-pip
sudo service mysql start
sudo mysql -e "SELECT VERSION() AS version_mysql;"
python3 --version
```

En Ubuntu normal con systemd también puedes usar `sudo systemctl start mysql`. En WSL la opción `sudo service mysql start` suele funcionar aunque systemd esté deshabilitado.

**Importante:** en muchas instalaciones Ubuntu el usuario MySQL `root` utiliza autenticación `auth_socket`, por eso `mysql -u root -p` puede fallar aunque `sudo mysql` funcione. Eso es normal. No necesitas cambiar el método de autenticación de root.

## U2. Clonar y preparar el entorno de Python

```bash
git clone https://github.com/plezzy/ObservaCiudad.git
cd ObservaCiudad
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r backend/requirements.txt
```

Si ya clonaste el repositorio anteriormente, entra a su carpeta y ejecuta `git pull origin master` antes de crear el entorno.

## U3. Crear esquema, datos y objetos SQL desde Bash

Desde la **raíz de ObservaCiudad**, ejecutar en este orden:

```bash
sudo mysql < database/01_schema.sql
sudo mysql < database/02_datos.sql
sudo mysql < database/03_vistas_consultas.sql
sudo mysql < database/04_funciones.sql
sudo mysql < database/05_triggers.sql
sudo mysql < database/06_procedimientos.sql
sudo mysql < database/07_roles_permisos.sql
```

Usa una base de demostración nueva. **Los scripts de esquema y semillas no son idempotentes**: no los ejecutes otra vez sobre una base existente con datos importantes.

Para verificar desde la terminal:

```bash
sudo mysql observaciudad -e "SHOW TABLES;"
sudo mysql observaciudad -e "SELECT COUNT(*) AS total_incidentes FROM incidente;"
sudo mysql observaciudad -e "SELECT fn_total_reportes_incidente(1) AS reportes_incidente_1;"
sudo mysql observaciudad -e "SELECT * FROM vw_incidentes_con_reportes LIMIT 5;"
```

Si deseas comprobar el esquema visual en Workbench más adelante, puedes conectarlo al mismo servidor y usar **Database → Reverse Engineer**. No es necesario para correr la API.

## U4. Crear una cuenta de MySQL para la API local

El backend conecta por TCP usando PyMySQL. No uses `root` con autenticación por socket. Abre una consola administradora:

```bash
sudo mysql
```

Dentro de MySQL, ejecuta estas instrucciones, **reemplazando la contraseña de ejemplo por una contraseña fuerte de tu elección**:

```sql
CREATE USER IF NOT EXISTS 'obs_api_local'@'localhost'
  IDENTIFIED BY 'REEMPLAZA_CON_UNA_CLAVE_SEGURA';
GRANT SELECT ON observaciudad.* TO 'obs_api_local'@'localhost';
GRANT INSERT, UPDATE, DELETE ON observaciudad.categoria TO 'obs_api_local'@'localhost';
GRANT EXECUTE ON observaciudad.* TO 'obs_api_local'@'localhost';
SHOW GRANTS FOR 'obs_api_local'@'localhost';
EXIT;
```

Esto permite leer datos, realizar el CRUD del catálogo `categoria` y llamar procedimientos/funciones. La cuenta solo es para uso local; los tres roles SQL de la rúbrica se crean aparte, en `07_roles_permisos.sql`, y sus cuentas quedan bloqueadas.

Si `obs_api_local` ya existía, `CREATE USER IF NOT EXISTS` **no cambia** su contraseña: usa `ALTER USER 'obs_api_local'@'localhost' IDENTIFIED BY 'NUEVA_CLAVE';` cuando corresponda, sin guardar contraseñas en Git.

## U5. Configurar credenciales y arrancar FastAPI

Desde la raíz del proyecto, con el entorno virtual activo, exporta las variables para **esa sesión**. Usa los ID de los usuarios ficticios de la semilla: ciudadano=1, moderador=9, administrador=10.

```bash
export DATABASE_URL='mysql+pymysql://obs_api_local:CLAVE_MYSQL@127.0.0.1:3306/observaciudad'
export DEMO_CITIZEN_USERNAME='ciudadano'
export DEMO_CITIZEN_PASSWORD='CAMBIA_CLAVE_CIUDADANO'
export DEMO_CITIZEN_ID='1'
export DEMO_MODERATOR_USERNAME='moderador'
export DEMO_MODERATOR_PASSWORD='CAMBIA_CLAVE_MODERADOR'
export DEMO_MODERATOR_ID='9'
export DEMO_ADMIN_USERNAME='administrador'
export DEMO_ADMIN_PASSWORD='CAMBIA_CLAVE_ADMIN'
export DEMO_ADMIN_ID='10'

python -m uvicorn backend.app.main:app --reload --host 127.0.0.1
```

**No copies estos valores de contraseña literalmente.** Una contraseña en `DATABASE_URL` que contenga caracteres reservados como `@`, `/` o `#` debe codificarse con percent-encoding en la URL. Para mantener secretos fuera del historial de Bash, configura las variables desde un archivo privado de entorno o desde un gestor de secretos; `.env` está ignorado por Git. El backend **no lee `.env` automáticamente**. Si decides usarlo con Bash, el archivo debe tener sintaxis shell válida (valores entre comillas cuando tengan caracteres especiales) y cargarse con:

```bash
set -a
source .env
set +a
```

La configuración de ejemplo está en `.env.example`; cambia cada clave y revisa el formato antes de cargarla.

Con la API levantada, abre **http://127.0.0.1:8000/docs** y usa **Authorize** para introducir una cuenta Basic de demostración. **Después continúa con la [guía paso a paso de pruebas funcionales en Swagger](06-api/pruebas-swagger.md)**: ciudadano, moderador, administrador, cuerpos JSON, códigos HTTP, validación de historial y resultados esperados. También puedes comprobar la salud desde otra terminal:

```bash
curl -s http://127.0.0.1:8000/health
```

La respuesta `{"status":"ok","service":"observaciudad"}` confirma el proceso HTTP, **no necesariamente la conexión con MySQL**. Para verificar la conexión, usa desde Swagger `GET /categorias` con una cuenta de demostración.

## U6. Ejecutar pruebas desde Ubuntu

Las pruebas SQL hacen cambios en el incidente 3 y su historial. **Solo ejecutar sobre una base desechable recién creada**, no sobre datos a conservar:

```bash
sudo mysql < tests/test_logica_negocio.sql
```

Las pruebas HTTP también escriben datos de ejemplo; requieren la BD inicializada y las variables de entorno exportadas:

```bash
python -m pytest -q tests/test_api.py
```

Resultado esperado en la suite HTTP: **10 pruebas aprobadas**. GitHub Actions ya las ejecutó correctamente sobre un contenedor MySQL 8, pero conviene repetirlas en tu equipo para comprobar instalación y configuración local.

## U7. Problemas frecuentes en Ubuntu

- `Can't connect to local MySQL server`: ejecutar `sudo service mysql start` y comprobar `sudo service mysql status`.
- `Access denied for user 'root'@'localhost'`: probar `sudo mysql` por autenticación `auth_socket`; no cambiar root innecesariamente.
- `Access denied for user 'obs_api_local'`: revisar la contraseña en `DATABASE_URL` y `SHOW GRANTS`, y comprobar si la cuenta se creó para `localhost`.
- `No module named venv`: instalar `python3-venv`.
- `externally-managed-environment`: activar `.venv` y usar `python -m pip` dentro de él, sin `sudo pip`.
- `Unknown database 'observaciudad'`: falta `01_schema.sql`.
- `PROCEDURE ... does not exist`: falta `06_procedimientos.sql`.
- `Access denied; you need CREATE ROUTINE`: instalar las rutinas con `sudo mysql` en tu servidor de pruebas.
- En **WSL**, si el navegador de Windows no abre `127.0.0.1:8000`, revisa el reenvío de puertos de WSL; evita publicar la API en redes externas.

**Seguridad:** la autenticación HTTP Basic, los usuarios ficticios y los privilegios de demostración son solo para uso académico local. No expongas esta API directamente a Internet.
