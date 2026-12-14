# ObservaCiudad: base de datos relacional para un observatorio comunitario de incidentes urbanos

**Bases de Datos, Universidad Nacional de Colombia — 2026-II**  
**Profesor:** David Julián Bustos Cortés  
**Integrantes:** Juan Pablo Sánchez Ibáñez y William Daniel Bonilla Arias  
**Fecha de entrega:** lunes 14 de diciembre de 2026  
**Versión PDF/Word:** `Informe_ObservaCiudad.pdf` y `Informe_ObservaCiudad.docx` en esta misma carpeta.

*Resumen*—Este documento presenta ObservaCiudad, una base de datos relacional en MySQL 8 que registra reportes ciudadanos sobre problemas urbanos, los consolida en incidentes, controla su ciclo de vida y conserva un historial auditable de cada cambio de estado. La lógica del negocio reside en el gestor mediante cuatro procedimientos almacenados (tres de ellos transaccionales con reversión), dos funciones, dos triggers, tres vistas y tres roles con privilegios diferenciados. Un backend en Python con FastAPI y el ORM SQLAlchemy expone esa lógica a través de 21 rutas HTTP. Se describen el modelo relacional, la matriz de permisos, ocho consultas en álgebra relacional y SQL, la justificación de los índices con planes de ejecución, tres vistas arquitectónicas y la verificación automática del sistema.

*Palabras clave*—bases de datos relacionales, MySQL, procedimientos almacenados, control de acceso basado en roles, FastAPI, SQLAlchemy.

# I. Introducción

En una ciudad, una misma situación —un hueco en la vía, una luminaria apagada, basuras acumuladas— suele ser reportada por varias personas en momentos distintos. Cuando esos reportes se registran de forma aislada, aparecen duplicados, se pierde la trazabilidad del estado de cada problema y resulta difícil identificar patrones por territorio o por tipo de daño.

ObservaCiudad es una base de datos relacional que organiza esa información: registra los reportes ciudadanos, los agrupa en incidentes urbanos, controla el ciclo de vida de cada incidente y conserva un historial auditable de sus cambios. Siguiendo el enfoque del curso, la lógica del negocio vive en la base de datos (procedimientos almacenados, funciones, triggers y vistas en MySQL 8 [1]) y un backend en Python con FastAPI [2] y el ORM SQLAlchemy [3] la expone mediante 21 rutas HTTP, sin duplicar reglas. El código fuente completo está disponible en https://github.com/plezzy/ObservaCiudad.

El documento sigue la estructura de la rúbrica del curso [7] y presenta el negocio, el modelo relacional en MySQL Workbench, la matriz de roles y permisos, las consultas en álgebra relacional y en SQL, los objetos de la base de datos, las vistas arquitectónicas y las conclusiones. Todos los datos son ficticios; el sistema es un prototipo académico y no sustituye los canales oficiales de atención.

# II. Descripción del negocio

*Dominio.* Observatorio comunitario de situaciones urbanas en Bogotá: daños en vías y andenes, alumbrado, residuos, parques, señalización, arbolado, drenaje, ciclorrutas y ruido.

*Actores.*

- *Ciudadano:* registra reportes sobre lo que observa, con su ubicación y evidencias (URI de fotografías u otros archivos).
- *Moderador:* consolida reportes en incidentes, registra seguimientos de verificación y cambia el estado de los incidentes.
- *Administrador:* mantiene los catálogos (categorías y ubicaciones), consulta usuarios y puede ejercer las funciones de moderación.

*Conceptos clave.* Un *reporte* es la observación de una persona en una ubicación. Un *incidente* es el problema urbano que puede estar respaldado por uno o varios reportes; a su vez, un mismo reporte puede describir varios incidentes cercanos. Por eso la relación reporte–incidente es *muchos a muchos* y se materializa en la tabla `reporte_incidente`.

*Procesos principales.*

1. Registro de un reporte y su asociación a un incidente, en una sola transacción.
2. Alta de un incidente en estado PENDIENTE, con su primer registro de historial y la asociación opcional a un reporte.
3. Seguimiento del incidente por parte de la moderación (observaciones verificadas o no).
4. Cambio de estado con registro automático e indivisible en el historial.
5. Indicadores: incidentes por categoría, pendientes por zona, reportes por incidente y días abierto.

*Reglas de negocio.*

- Solo usuarios *activos* pueden reportar; la descripción es obligatoria.
- Solo *moderadores o administradores activos* pueden registrar seguimientos, crear incidentes y cambiar estados.
- Las transiciones válidas son únicamente `PENDIENTE → VERIFICADO → EN_SEGUIMIENTO → RESUELTO`.
- Para pasar a RESUELTO debe existir al menos un seguimiento *verificado*; al resolver se registra `fecha_cierre`.
- Todo cambio de estado deja un registro en `historial_estado` (estado anterior, nuevo, responsable, fecha y motivo).

# III. Modelo relacional en Workbench

El modelo de datos se construyó en tres niveles, cada uno más cercano a la implementación que el anterior [4]: conceptual (qué información maneja el negocio), lógico (cómo se organiza en relaciones) y físico (cómo se implementa en MySQL 8). Los tres usan la notación pata de cuervo: dos rayas indican «uno y solo uno»; el círculo con la pata, «cero o muchos»; y el círculo con una raya, «cero o uno».

## A. Modelo conceptual

La Fig. 1 muestra las nueve entidades del negocio con sus atributos; el identificador de cada una aparece subrayado. En este nivel no hay claves foráneas ni tipos de datos: las relaciones se expresan con líneas y un verbo. Un usuario presenta reportes, redacta seguimientos y registra cambios de estado; una ubicación localiza reportes e incidentes; una categoría clasifica incidentes; y un estado es el estado actual de un incidente y el estado anterior o nuevo de cada cambio. La relación entre reporte e incidente es de muchos a muchos («describe») y tiene su propio atributo, la fecha de asociación.

![Fig. 1. Modelo conceptual de ObservaCiudad (notación pata de cuervo).](<../../docs/02-conceptual/modelo-conceptual.png>)

## B. Modelo lógico relacional

En el modelo lógico (Fig. 2) cada entidad se convierte en una relación (tabla) con su clave primaria (PK), y cada relación 1:N se representa con una clave foránea (FK) en la tabla del lado «muchos». La relación N:M entre reporte e incidente se transforma en la tabla `reporte_incidente`, cuya PK compuesta (`id_reporte`, `id_incidente`) está formada por dos FK e impide asociar dos veces el mismo par. Las relaciones con `estado` desde el historial se distinguen por dos FK distintas: `id_estado_anterior` (opcional) e `id_estado_nuevo`. Todavía no se usan tipos de datos del gestor.

![Fig. 2. Modelo lógico relacional: tablas, claves primarias y foráneas.](<../../docs/03-logico/modelo-logico.png>)

*Normalización.* El esquema está en tercera forma normal (3FN) [4]: los atributos son atómicos y no hay grupos repetitivos (1FN); en la única tabla con clave compuesta, `reporte_incidente`, el atributo `fecha_asociacion` depende del par completo (2FN); y categorías, estados y ubicaciones se separan en tablas propias para eliminar dependencias transitivas desde `incidente` (3FN).

## C. Modelo físico en MySQL Workbench

El modelo físico (Fig. 3) se construyó en MySQL Workbench (`docs/04-fisico/diagramERR.mwb`) y coincide con el script `database/01_schema.sql`; una prueba automática (`tests/test_workbench_model.py`) compara las tablas y vistas del archivo `.mwb` con el DDL. Este nivel añade los tipos de datos de MySQL, las restricciones `NOT NULL`, `DEFAULT` y `CHECK`, los índices, los triggers y el motor InnoDB.

![Fig. 3. Modelo físico (EER) de ObservaCiudad en MySQL Workbench.](<../../docs/04-fisico/diagrama-ERR.png>)

La Tabla I resume las diez tablas.

Table: Tabla I. Tablas del modelo relacional

| Tabla | Clave primaria | Claves foráneas | Descripción |
|----------------|----------------------|--------------------------|------------------------------------|
| `usuario` | id_usuario | — | Personas y su perfil (CIUDADANO, MODERADOR, ADMINISTRADOR) |
| `categoria` | id_categoria | — | Catálogo de tipos de incidente |
| `ubicacion` | id_ubicacion | — | Localidad, barrio, referencia y coordenadas |
| `estado` | id_estado | — | Catálogo del ciclo de vida |
| `incidente` | id_incidente | categoria, ubicacion, estado | Problema urbano consolidado |
| `reporte` | id_reporte | usuario, ubicacion | Observación ciudadana |
| `reporte_incidente` | (id_reporte, id_incidente) | reporte, incidente | *Relación N:M* con fecha de asociación |
| `evidencia` | id_evidencia | reporte | Archivos de soporte de un reporte |
| `seguimiento` | id_seguimiento | incidente, usuario | Observaciones de moderación |
| `historial_estado` | id_historial | incidente, estado (×2), usuario | Auditoría de cambios de estado |

*Cardinalidades.* `usuario` 1:N `reporte`, `seguimiento` e `historial_estado`; `reporte` N:M `incidente` mediante `reporte_incidente`; `incidente` N:1 `categoria`, `ubicacion` y `estado`; `incidente` 1:N `seguimiento` e `historial_estado`; `reporte` 1:N `evidencia`.

*Restricciones de integridad.* Además de PK, FK y `UNIQUE` (correo de usuario, nombres de catálogos), se definieron `CHECK` sobre rangos de latitud y longitud, coherencia del par de coordenadas y `fecha_cierre ≥ fecha_creacion`. Al eliminar un reporte se eliminan en cascada sus evidencias y asociaciones.

*Datos de prueba.* `database/02_datos.sql` carga 10 o más registros en cada tabla principal: 10 usuarios, 10 categorías, 10 ubicaciones, 10 incidentes, 12 reportes, 13 asociaciones N:M, 10 evidencias, 10 seguimientos y 16 registros de historial coherentes con el estado de cada incidente. El catálogo `estado` tiene 4 filas porque el ciclo de vida solo tiene cuatro estados.

## D. Evolución entre los modelos

La Fig. 4 sigue la relación entre reporte e incidente a lo largo de los tres niveles. En el conceptual es una relación N:M directa con un atributo propio; en el lógico se convierte en la tabla puente `reporte_incidente`, con PK compuesta y dos FK, y la N:M queda descompuesta en dos relaciones 1:N; en el físico cada columna recibe su tipo de MySQL y aparecen la clave primaria compuesta, el índice que MySQL crea para la FK de `id_incidente`, el borrado en cascada desde `reporte` y el motor InnoDB.

![Fig. 4. Evolución del modelo en la relación reporte–incidente: conceptual, lógico y físico.](<../../docs/04-fisico/evolucion-modelo.png>)

# IV. Matriz de perfiles

La Tabla II resume la matriz. Se definieron tres roles MySQL en `database/07_roles_permisos.sql`, cada uno asignado a una cuenta (`obs_ciudadano`, `obs_moderador` y `obs_administrador`, todas `@localhost`). Las cuentas se crean *bloqueadas* y sin contraseña en el repositorio; el administrador local les asigna una clave y las desbloquea.

Table: Tabla II. Matriz de perfiles y permisos

| Objeto / operación | Ciudadano | Moderador | Administrador |
|--------------------------------------|:-------------------:|:-------------------:|:-------------------:|
| SELECT en las 3 vistas | Sí | Sí | Sí |
| EXECUTE en las 2 funciones | Sí | Sí | Sí |
| SELECT categoria, estado, ubicacion | Sí | Sí | Sí |
| EXECUTE `sp_registrar_reporte` | Sí | Sí | Sí |
| SELECT reporte, incidente, seguimiento | No | Sí | Sí |
| SELECT historial_estado | No | Sí | Sí |
| EXECUTE `sp_registrar_seguimiento` | No | Sí | Sí |
| EXECUTE `sp_cambiar_estado_incidente` | No | Sí | Sí |
| EXECUTE `sp_crear_incidente` | No | Sí | Sí |
| SELECT usuario | No | No | Sí |
| INSERT / UPDATE categoria, ubicacion | No | No | Sí |
| UPDATE directo de `incidente` o DELETE de historial | No | No | No |

Ningún rol puede modificar el estado de un incidente directamente: solo a través de `sp_cambiar_estado_incidente`, que siempre escribe el historial. Así se protege la auditoría incluso frente al administrador.

*Verificación.* El script `tests/test_roles_permisos.sh` desbloquea temporalmente las cuentas, comprueba 15 casos permitidos y denegados y vuelve a bloquearlas. Extracto de su ejecución sobre MySQL 8.0:

```text
OK   [ciudadano] permitido: SELECT COUNT(*) FROM vw_resumen_por_categoria
OK   [ciudadano] permitido: CALL sp_registrar_reporte(1,1,'Prueba de rol',1,@r)
OK   [ciudadano] denegado: SELECT * FROM usuario
OK   [ciudadano] denegado: UPDATE incidente SET id_estado=4 WHERE id_incidente=1
OK   [ciudadano] denegado: CALL sp_cambiar_estado_incidente(1,2,9,'x')
OK   [moderador] permitido: CALL sp_cambiar_estado_incidente(1,2,9,'Verificado...')
OK   [moderador] denegado: INSERT INTO categoria(nombre) VALUES('No permitido')
OK   [administrador] permitido: SELECT COUNT(*) FROM usuario
OK   [administrador] denegado: UPDATE incidente SET id_estado=1 WHERE id_incidente=1
OK   [administrador] denegado: DELETE FROM historial_estado
OK: matriz de roles verificada
```

Los mensajes de MySQL en los casos denegados son, por ejemplo, `ERROR 1142: UPDATE command denied to user 'obs_ciudadano'@'localhost' for table 'incidente'` y `ERROR 1370: execute command denied ... for routine 'observaciudad.sp_cambiar_estado_incidente'`.

*Perfiles de la aplicación.* Además de los roles del gestor, la columna `usuario.perfil` define el perfil de negocio. El backend aplica la misma matriz en cada ruta HTTP (Apéndice A) y las rutinas vuelven a validar el perfil dentro de la base.

# V. Consultas en álgebra relacional

Abreviaturas: `I`=incidente, `C`=categoria, `U`=ubicacion, `E`=estado, `R`=reporte, `RI`=reporte_incidente, `US`=usuario, `S`=seguimiento, `EV`=evidencia. Se usa álgebra relacional extendida [4], [5]: π (proyección), σ (selección), ⋈ (reunión con condición), ⟕ (reunión externa izquierda), γ (agrupación con agregación), τ (ordenación) y ▷ (anti-reunión). Cada expresión corresponde a la consulta SQL del mismo número en la Sección VI.

*Q1. Número de incidentes por categoría* (incluye categorías sin incidentes)

<p>T1 ← C ⟕<sub>C.id_categoria = I.id_categoria</sub> I<br>
T2 ← γ<sub>C.id_categoria, C.nombre; COUNT(I.id_incidente)→total</sub> (T1)<br>
Q1 ← τ<sub>total DESC</sub> ( π<sub>C.nombre, total</sub> (T2) )</p>

*Q2. Localidades con más incidentes*

<p>T1 ← I ⋈<sub>I.id_ubicacion = U.id_ubicacion</sub> U<br>
Q2 ← τ<sub>total DESC</sub> ( γ<sub>U.localidad; COUNT(*)→total</sub> (T1) )</p>

*Q3. Número de reportes por incidente*

<p>T1 ← I ⟕<sub>I.id_incidente = RI.id_incidente</sub> RI<br>
Q3 ← τ<sub>reportes DESC</sub> ( γ<sub>I.id_incidente, I.titulo; COUNT(RI.id_reporte)→reportes</sub> (T1) )</p>

*Q4. Usuarios que más reportan* (de cualquier perfil)

<p>T1 ← US ⟕<sub>US.id_usuario = R.id_usuario</sub> R<br>
Q4 ← τ<sub>reportes DESC</sub> ( γ<sub>US.id_usuario, US.nombre; COUNT(R.id_reporte)→reportes</sub> (T1) )</p>

*Q5. Incidentes pendientes con su ubicación*

<p>T1 ← ( I ⋈<sub>I.id_estado = E.id_estado</sub> E ) ⋈<sub>I.id_ubicacion = U.id_ubicacion</sub> U<br>
Q5 ← π<sub>I.id_incidente, I.titulo, U.localidad, U.barrio</sub> ( σ<sub>E.nombre = 'PENDIENTE'</sub> (T1) )</p>

*Q6. Seguimientos verificados y su responsable*

<p>T1 ← ( S ⋈<sub>S.id_incidente = I.id_incidente</sub> I ) ⋈<sub>S.id_usuario = US.id_usuario</sub> US<br>
Q6 ← π<sub>S.id_seguimiento, I.titulo, US.nombre, S.fecha_seguimiento</sub> ( σ<sub>S.verificado = TRUE</sub> (T1) )</p>

*Q7. Reportes asociados a más de un incidente* (la selección después de agrupar equivale a `HAVING`)

<p>T1 ← R ⋈<sub>R.id_reporte = RI.id_reporte</sub> RI<br>
Q7 ← σ<sub>incidentes > 1</sub> ( γ<sub>R.id_reporte; COUNT(*)→incidentes</sub> (T1) )</p>

*Q8. Incidentes sin ninguna evidencia asociada* (anti-reunión, equivalente a `NOT EXISTS`)

<p>CON_EV ← π<sub>RI.id_incidente</sub> ( RI ⋈<sub>RI.id_reporte = EV.id_reporte</sub> EV )<br>
Q8 ← π<sub>I.id_incidente, I.titulo</sub> ( I ▷<sub>I.id_incidente = CON_EV.id_incidente</sub> CON_EV )</p>

Forma equivalente con álgebra clásica, usando diferencia de conjuntos:

<p>Q8 ← π<sub>id_incidente, titulo</sub> ( I ⋈ ( π<sub>id_incidente</sub> (I) − CON_EV ) )</p>

# VI. Consultas en SQL

Las ocho consultas están en `database/03_vistas_consultas.sql`. Siete usan JOIN y cinco usan agregación (`COUNT` con `GROUP BY`), por encima del mínimo de 3 y 2 que pide la rúbrica.

*Q1. Total de incidentes por categoría (JOIN, agregado)*

```sql
SELECT c.nombre,COUNT(i.id_incidente) total FROM categoria c
LEFT JOIN incidente i ON i.id_categoria=c.id_categoria
GROUP BY c.id_categoria,c.nombre ORDER BY total DESC;
```

*Q2. Localidades con más incidentes (JOIN, agregado)*

```sql
SELECT u.localidad,COUNT(*) total FROM incidente i
JOIN ubicacion u ON u.id_ubicacion=i.id_ubicacion
GROUP BY u.localidad ORDER BY total DESC;
```

*Q3. Reportes por incidente (JOIN, agregado)*

```sql
SELECT i.id_incidente,i.titulo,COUNT(ri.id_reporte) reportes FROM incidente i
LEFT JOIN reporte_incidente ri ON ri.id_incidente=i.id_incidente
GROUP BY i.id_incidente,i.titulo ORDER BY reportes DESC;
```

*Q4. Usuarios que más reportan, de cualquier perfil (JOIN, agregado)*

```sql
SELECT us.id_usuario,us.nombre,COUNT(r.id_reporte) reportes FROM usuario us
LEFT JOIN reporte r ON r.id_usuario=us.id_usuario
GROUP BY us.id_usuario,us.nombre ORDER BY reportes DESC;
```

*Q5. Incidentes pendientes con su ubicación (JOIN)*

```sql
SELECT i.id_incidente,i.titulo,u.localidad,u.barrio FROM incidente i
JOIN estado e ON e.id_estado=i.id_estado JOIN ubicacion u ON u.id_ubicacion=i.id_ubicacion
WHERE e.nombre='PENDIENTE';
```

*Q6. Seguimientos verificados (JOIN)*

```sql
SELECT s.id_seguimiento,i.titulo,us.nombre,s.fecha_seguimiento FROM seguimiento s
JOIN incidente i ON i.id_incidente=s.id_incidente JOIN usuario us ON us.id_usuario=s.id_usuario
WHERE s.verificado=TRUE;
```

*Q7. Reportes sobre múltiples incidentes (JOIN, GROUP BY, HAVING)*

```sql
SELECT r.id_reporte,COUNT(*) incidentes FROM reporte r
JOIN reporte_incidente ri ON ri.id_reporte=r.id_reporte
GROUP BY r.id_reporte HAVING COUNT(*)>1;
```

*Q8. Incidentes sin evidencia asociada de ningún tipo (NOT EXISTS)*

```sql
SELECT i.id_incidente,i.titulo FROM incidente i WHERE NOT EXISTS (
 SELECT 1 FROM reporte_incidente ri JOIN evidencia ev ON ev.id_reporte=ri.id_reporte
 WHERE ri.id_incidente=i.id_incidente);
```

# VII. Objetos de la base de datos

## A. Vistas

Table: Tabla III. Vistas de la base de datos

| Vista | Propósito | Ruta HTTP |
|--------------------------------|-------------------------------------------|-------------------------|
| `vw_incidentes_con_reportes` | Incidente con categoría, estado y número de reportes | `GET /indicadores/reportes` |
| `vw_pendientes_por_zona` | Incidentes pendientes por localidad y barrio | `GET /indicadores/pendientes` |
| `vw_resumen_por_categoria` | Total de incidentes por categoría (incluye las vacías) | `GET /indicadores/categorias` |

```sql
CREATE OR REPLACE VIEW vw_incidentes_con_reportes AS
 SELECT i.id_incidente,i.titulo,c.nombre categoria,e.nombre estado,COUNT(ri.id_reporte) total_reportes
 FROM incidente i JOIN categoria c ON c.id_categoria=i.id_categoria
 JOIN estado e ON e.id_estado=i.id_estado
 LEFT JOIN reporte_incidente ri ON ri.id_incidente=i.id_incidente
 GROUP BY i.id_incidente,i.titulo,c.nombre,e.nombre;

CREATE OR REPLACE VIEW vw_pendientes_por_zona AS
 SELECT u.localidad,u.barrio,COUNT(*) incidentes_pendientes
 FROM incidente i JOIN ubicacion u ON u.id_ubicacion=i.id_ubicacion
 JOIN estado e ON e.id_estado=i.id_estado
 WHERE e.nombre='PENDIENTE' GROUP BY u.localidad,u.barrio;

CREATE OR REPLACE VIEW vw_resumen_por_categoria AS
 SELECT c.id_categoria,c.nombre categoria,COUNT(i.id_incidente) total_incidentes
 FROM categoria c LEFT JOIN incidente i ON i.id_categoria=c.id_categoria
 GROUP BY c.id_categoria,c.nombre;
```

## B. Índices

MySQL crea automáticamente índices para las PK, los `UNIQUE` y las FK. Los tres índices adicionales responden a patrones de consulta concretos del negocio; su uso se verificó con `EXPLAIN` en MySQL 8.0 tras `ANALYZE TABLE` [1].

```sql
CREATE INDEX idx_ubicacion_zona ON ubicacion(localidad,barrio);
CREATE INDEX idx_incidente_categoria_estado ON incidente(id_categoria,id_estado);
CREATE INDEX idx_historial_incidente_fecha ON historial_estado(id_incidente,fecha_cambio);
```

*`idx_ubicacion_zona (localidad, barrio)`.* Las consultas territoriales filtran y agrupan por localidad y barrio (Q2, `vw_pendientes_por_zona`). El índice compuesto resuelve la búsqueda por zona sin leer la tabla completa y, como contiene ambas columnas, la cubre por completo (`Using index`).

Table: Tabla IV. Plan de ejecución con idx\_ubicacion\_zona

| table | type | key | ref | rows | Extra |
|----------------|-------|--------------------------------|--------------|-------|--------------|
| ubicacion | ref | idx_ubicacion_zona | const,const | 1 | Using index |

Consulta analizada: `EXPLAIN SELECT localidad, barrio FROM ubicacion WHERE localidad='Suba' AND barrio='Niza';`

*`idx_incidente_categoria_estado (id_categoria, id_estado)`.* El tablero de moderación filtra incidentes por categoría y estado a la vez (por ejemplo, alumbrado pendiente). El optimizador lo prefiere sobre el índice simple de la FK de estado. Además, como `id_categoria` es su primera columna, MySQL lo reutiliza como índice de la FK `fk_inc_categoria` y no crea uno adicional (se comprobó con `SHOW INDEX FROM incidente`).

Table: Tabla V. Plan de ejecución con idx\_incidente\_categoria\_estado

| table | type | possible_keys | key | ref | rows | Extra |
|------------|------|--------------------------|---------------------------|-----------|------|------------|
| incidente | ref | fk_inc_estado, idx_incidente_categoria_estado | idx_incidente_categoria_estado | const,const | 2 | Using index |

Consulta analizada: `EXPLAIN SELECT id_incidente FROM incidente WHERE id_categoria=1 AND id_estado=1;`

*`idx_historial_incidente_fecha (id_incidente, fecha_cambio)`.* La ruta `GET /incidentes/{id}/historial` consulta el historial de un incidente en orden cronológico. El índice localiza las filas del incidente y las entrega ya ordenadas, por lo que no aparece `Using filesort`. Es la tabla que más crece, porque recibe una fila por cada cambio.

Table: Tabla VI. Plan de ejecución con idx\_historial\_incidente\_fecha

| table | type | key | ref | rows | Extra |
|----------------|-------|--------------------------------|--------------|-------|--------------|
| historial_estado | ref | idx_historial_incidente_fecha | const | 3 | — |

Consulta analizada: `EXPLAIN SELECT * FROM historial_estado WHERE id_incidente=5 ORDER BY fecha_cambio;`

## C. Procedimientos almacenados

Table: Tabla VII. Procedimientos almacenados

| Procedimiento | Transacción | Qué hace | Ruta HTTP |
|--------------------------|:----------:|----------------------------------------|----------------------|
| `sp_registrar_reporte` | Sí | Inserta el reporte y su asociación N:M; si el incidente no existe, la FK falla y el `ROLLBACK` deshace también el reporte | `POST /reportes` |
| `sp_cambiar_estado_incidente` | Sí | Valida responsable, motivo y transición; actualiza el estado e inserta el historial de forma atómica | `POST /incidentes/{id}/estado` |
| `sp_crear_incidente` | Sí | Crea el incidente en PENDIENTE, su primer historial y, si se indica, la asociación con un reporte | `POST /incidentes` |
| `sp_registrar_seguimiento` | No | Inserta un seguimiento; el trigger valida al responsable | `POST /incidentes/{id}/seguimientos` |

Los tres procedimientos transaccionales usan `START TRANSACTION … COMMIT` y un `EXIT HANDLER FOR SQLEXCEPTION` que ejecuta `ROLLBACK` y `RESIGNAL`, de modo que el error llega al backend sin dejar datos a medias. La suite `tests/test_logica_negocio.sql` comprueba ese rollback provocando errores después del primer `INSERT` y verificando que el conteo de filas no cambia.

```sql
-- Importante: los procedimientos 1, 2 y 4 administran sus propias transacciones.
-- No deben llamarse dentro de otra transaccion que el backend espere controlar.
DELIMITER $$

-- SP1: crea un reporte y lo asocia a un incidente de forma atómica.
-- La FK en reporte_incidente puede fallar después de insertar el reporte;
-- el EXIT HANDLER debe revertir AMBAS operaciones.
CREATE PROCEDURE sp_registrar_reporte(
  IN p_id_usuario INT UNSIGNED,
  IN p_id_ubicacion INT UNSIGNED,
  IN p_descripcion TEXT,
  IN p_id_incidente INT UNSIGNED,
  OUT p_id_reporte INT UNSIGNED
)
SQL SECURITY DEFINER
BEGIN
  DECLARE v_usuario_activo TINYINT DEFAULT NULL;
  DECLARE v_incidente INT UNSIGNED DEFAULT NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_id_reporte = NULL;
    RESIGNAL;
  END;

  SET p_id_reporte = NULL;
  START TRANSACTION;
  SELECT activo INTO v_usuario_activo FROM usuario
    WHERE id_usuario = p_id_usuario FOR UPDATE;
  IF COALESCE(v_usuario_activo,0) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Usuario inexistente o inactivo';
  END IF;
  IF p_descripcion IS NULL OR CHAR_LENGTH(TRIM(p_descripcion))=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Descripcion obligatoria';
  END IF;

  INSERT INTO reporte(id_usuario, id_ubicacion, descripcion)
  VALUES(p_id_usuario, p_id_ubicacion, p_descripcion);
  SET p_id_reporte = LAST_INSERT_ID();

  -- Si el incidente no existe, la FK falla después del INSERT anterior:
  -- el handler deshace la creación del reporte.
  INSERT INTO reporte_incidente(id_reporte,id_incidente)
  VALUES(p_id_reporte,p_id_incidente);
  COMMIT;
END$$

-- SP2: cambia el estado y registra el historial en UNA transacción.
-- Flujo: PENDIENTE -> VERIFICADO -> EN_SEGUIMIENTO -> RESUELTO.
CREATE PROCEDURE sp_cambiar_estado_incidente(
  IN p_id_incidente INT UNSIGNED,
  IN p_id_estado_nuevo TINYINT UNSIGNED,
  IN p_id_responsable INT UNSIGNED,
  IN p_motivo VARCHAR(500)
)
SQL SECURITY DEFINER
BEGIN
  DECLARE v_anterior TINYINT UNSIGNED DEFAULT NULL;
  DECLARE v_nombre_anterior VARCHAR(40) DEFAULT NULL;
  DECLARE v_nombre_nuevo VARCHAR(40) DEFAULT NULL;
  DECLARE v_perfil VARCHAR(30) DEFAULT NULL;
  DECLARE v_activo TINYINT DEFAULT NULL;
  DECLARE v_verificaciones INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  SELECT perfil,activo INTO v_perfil,v_activo
    FROM usuario WHERE id_usuario=p_id_responsable FOR UPDATE;
  IF COALESCE(v_activo,0)=0 OR v_perfil IS NULL OR
    v_perfil NOT IN ('MODERADOR','ADMINISTRADOR') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Responsable sin permisos';
  END IF;
  IF p_motivo IS NULL OR CHAR_LENGTH(TRIM(p_motivo))=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Motivo obligatorio';
  END IF;
  SELECT id_estado INTO v_anterior FROM incidente
    WHERE id_incidente=p_id_incidente FOR UPDATE;
  IF v_anterior IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Incidente inexistente';
  END IF;
  SELECT nombre INTO v_nombre_anterior FROM estado
    WHERE id_estado=v_anterior;
  SELECT nombre INTO v_nombre_nuevo FROM estado
    WHERE id_estado=p_id_estado_nuevo;
  IF v_nombre_nuevo IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Estado destino inexistente';
  END IF;
  IF NOT (
    (v_nombre_anterior='PENDIENTE' AND v_nombre_nuevo='VERIFICADO') OR
    (v_nombre_anterior='VERIFICADO' AND v_nombre_nuevo='EN_SEGUIMIENTO') OR
    (v_nombre_anterior='EN_SEGUIMIENTO' AND v_nombre_nuevo='RESUELTO')
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Transicion de estado invalida';
  END IF;

  IF v_nombre_nuevo='RESUELTO' THEN
    SELECT COUNT(*) INTO v_verificaciones FROM seguimiento
      WHERE id_incidente=p_id_incidente AND verificado=TRUE;
    IF v_verificaciones=0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Se requiere un seguimiento verificado';
    END IF;
  END IF;
  UPDATE incidente
    SET id_estado=p_id_estado_nuevo,
        fecha_cierre=IF(v_nombre_nuevo='RESUELTO',CURRENT_TIMESTAMP,NULL)
    WHERE id_incidente=p_id_incidente;
  INSERT INTO historial_estado(
    id_incidente,id_estado_anterior,id_estado_nuevo,
    id_usuario_responsable,motivo
  ) VALUES(
    p_id_incidente,v_anterior,p_id_estado_nuevo,p_id_responsable,p_motivo
  );
  COMMIT;
END$$

-- SP3: seguimiento por parte de moderador; trigger refuerza la validación.
CREATE PROCEDURE sp_registrar_seguimiento(
  IN p_id_incidente INT UNSIGNED,
  IN p_id_usuario INT UNSIGNED,
  IN p_observacion TEXT,
  IN p_verificado BOOLEAN,
  OUT p_id_seguimiento INT UNSIGNED
)
SQL SECURITY DEFINER
BEGIN
  SET p_id_seguimiento=NULL;
  INSERT INTO seguimiento(id_incidente,id_usuario,observacion,verificado)
  VALUES(p_id_incidente,p_id_usuario,p_observacion,COALESCE(p_verificado,FALSE));
  SET p_id_seguimiento=LAST_INSERT_ID();
END$$
-- SP4: crea un incidente en estado PENDIENTE, registra su alta en el
-- historial y, opcionalmente, lo asocia a un reporte existente (N:M).
-- Todo ocurre en una transacción: si falla cualquier paso se revierte.
CREATE PROCEDURE sp_crear_incidente(
  IN p_titulo VARCHAR(160),
  IN p_descripcion TEXT,
  IN p_id_categoria SMALLINT UNSIGNED,
  IN p_id_ubicacion INT UNSIGNED,
  IN p_id_responsable INT UNSIGNED,
  IN p_id_reporte INT UNSIGNED,
  OUT p_id_incidente INT UNSIGNED
)
SQL SECURITY DEFINER
BEGIN
  DECLARE v_perfil VARCHAR(30) DEFAULT NULL;
  DECLARE v_activo TINYINT DEFAULT NULL;
  DECLARE v_pendiente TINYINT UNSIGNED DEFAULT NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_id_incidente = NULL;
    RESIGNAL;
  END;

  SET p_id_incidente = NULL;
  START TRANSACTION;
  SELECT perfil,activo INTO v_perfil,v_activo
    FROM usuario WHERE id_usuario=p_id_responsable FOR UPDATE;
  IF COALESCE(v_activo,0)=0 OR v_perfil IS NULL OR
    v_perfil NOT IN ('MODERADOR','ADMINISTRADOR') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Responsable sin permisos';
  END IF;
  IF p_titulo IS NULL OR CHAR_LENGTH(TRIM(p_titulo))=0 OR
     p_descripcion IS NULL OR CHAR_LENGTH(TRIM(p_descripcion))=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Titulo y descripcion obligatorios';
  END IF;
  SELECT id_estado INTO v_pendiente FROM estado WHERE nombre='PENDIENTE';
  IF v_pendiente IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Catalogo de estados incompleto';
  END IF;

  -- Las FK de categoria y ubicacion rechazan valores inexistentes.
  INSERT INTO incidente(titulo,descripcion,id_categoria,id_ubicacion,id_estado)
  VALUES(p_titulo,p_descripcion,p_id_categoria,p_id_ubicacion,v_pendiente);
  SET p_id_incidente = LAST_INSERT_ID();

  INSERT INTO historial_estado(
    id_incidente,id_estado_anterior,id_estado_nuevo,id_usuario_responsable,motivo
  ) VALUES(p_id_incidente,NULL,v_pendiente,p_id_responsable,'Registro inicial del incidente');

  -- Si el reporte no existe, la FK falla y se revierte todo lo anterior.
  IF p_id_reporte IS NOT NULL THEN
    INSERT INTO reporte_incidente(id_reporte,id_incidente)
    VALUES(p_id_reporte,p_id_incidente);
  END IF;
  COMMIT;
END$$
DELIMITER ;
```

## D. Funciones

Table: Tabla VIII. Funciones

| Función | Retorna | Ruta HTTP |
|----------------------------------|--------------------------------------|----------------------------|
| `fn_total_reportes_incidente(id)` | Número de reportes asociados (NULL si el incidente no existe) | `GET /incidentes/{id}/total-reportes` |
| `fn_dias_abierto_incidente(id)` | Días desde la creación hasta el cierre o hasta hoy | `GET /incidentes/{id}/dias-abierto` |

```sql
-- Requiere permisos CREATE ROUTINE. En MySQL con binary logging pueden
-- aplicarse restricciones administrativas adicionales a funciones almacenadas.
DELIMITER $$

CREATE FUNCTION fn_total_reportes_incidente(p_id_incidente INT UNSIGNED)
RETURNS INT UNSIGNED
NOT DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_existe INT DEFAULT 0;
  DECLARE v_total INT UNSIGNED DEFAULT 0;
  SELECT COUNT(*) INTO v_existe FROM incidente WHERE id_incidente = p_id_incidente;
  IF v_existe = 0 THEN
    RETURN NULL;
  END IF;
  SELECT COUNT(*) INTO v_total FROM reporte_incidente
    WHERE id_incidente = p_id_incidente;
  RETURN v_total;
END$$

CREATE FUNCTION fn_dias_abierto_incidente(p_id_incidente INT UNSIGNED)
RETURNS INT
NOT DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_fecha_inicio DATETIME DEFAULT NULL;
  DECLARE v_fecha_fin DATETIME DEFAULT NULL;
  SELECT fecha_creacion, fecha_cierre INTO v_fecha_inicio, v_fecha_fin
  FROM incidente WHERE id_incidente = p_id_incidente;
  IF v_fecha_inicio IS NULL THEN RETURN NULL; END IF;
  RETURN DATEDIFF(COALESCE(DATE(v_fecha_fin), CURRENT_DATE()), DATE(v_fecha_inicio));
END$$
DELIMITER ;
```

## E. Triggers

Table: Tabla IX. Triggers

| Trigger | Evento | Regla |
|----------------------------|----------------------------|--------------------------------------------|
| `trg_reporte_usuario_activo` | BEFORE INSERT ON reporte | Rechaza reportes de usuarios inexistentes o inactivos y descripciones vacías |
| `trg_seguimiento_moderador` | BEFORE INSERT ON seguimiento | Solo moderadores o administradores activos; la observación no puede estar vacía |

Los triggers protegen las reglas aunque alguien inserte directamente en las tablas sin pasar por los procedimientos.

```sql
-- Dos validaciones de negocio en la BD. No reemplazan la autenticación HTTP.
DELIMITER $$

CREATE TRIGGER trg_reporte_usuario_activo
BEFORE INSERT ON reporte
FOR EACH ROW
BEGIN
  DECLARE v_activo TINYINT DEFAULT NULL;
  SELECT activo INTO v_activo
  FROM usuario WHERE id_usuario = NEW.id_usuario;
  IF COALESCE(v_activo, 0) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'El reporte requiere un usuario existente y activo';
  END IF;
  IF CHAR_LENGTH(TRIM(NEW.descripcion)) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La descripcion del reporte es obligatoria';
  END IF;
END$$

CREATE TRIGGER trg_seguimiento_moderador
BEFORE INSERT ON seguimiento
FOR EACH ROW
BEGIN
  DECLARE v_perfil VARCHAR(30) DEFAULT NULL;
  DECLARE v_activo TINYINT DEFAULT NULL;
  SELECT perfil, activo INTO v_perfil, v_activo
  FROM usuario WHERE id_usuario = NEW.id_usuario;
  IF COALESCE(v_activo,0)=0 OR
     v_perfil IS NULL OR v_perfil NOT IN ('MODERADOR','ADMINISTRADOR') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo moderadores activos pueden registrar seguimiento';
  END IF;
  IF CHAR_LENGTH(TRIM(NEW.observacion)) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La observacion no puede estar vacia';
  END IF;
END$$
DELIMITER ;
```

# VIII. Vistas arquitectónicas

## A. Vista de descomposición

Las vistas siguen el enfoque de [6]. La vista de descomposición (Fig. 5) muestra qué hace el sistema y cómo se agrupan sus funcionalidades. Sigue las convenciones del curso: el sistema de información (ObservaCiudad) se divide en cinco módulos funcionales (Usuarios y acceso, Reportes ciudadanos, Gestión de incidentes, Catálogos e Indicadores), estos en nueve submódulos y estos en 23 funcionalidades.

Cada funcionalidad está implementada: las de consulta y CRUD corresponden a rutas HTTP con el ORM (Tabla X); registrar reporte, crear incidente, cambiar estado y registrar seguimiento se apoyan en los procedimientos almacenados (Tabla VII); y los indicadores, en las funciones y las vistas de la base de datos (Tablas VIII y III). Las ubicaciones, los estados y las evidencias se gestionan directamente en la base de datos, por lo que no aparecen como funcionalidades de la API.

![Fig. 5. Vista de descomposición: sistema de información, módulos, submódulos y funcionalidades.](<../../docs/05-arquitectura/diagramas/descomposicion.png>)

## B. Vista de componentes y conectores

La Fig. 6 muestra los componentes en ejecución y cómo se comunican. El cliente (Swagger UI) habla HTTP/JSON con FastAPI. FastAPI resuelve la autenticación mediante dependencias y accede a MySQL a través de SQLAlchemy y el driver PyMySQL (protocolo MySQL sobre TCP 3306). Dentro del servidor, las rutinas escriben en las tablas en transacción, los triggers y las restricciones validan cada operación DML y los roles controlan qué rutinas puede ejecutar cada cuenta.

![Fig. 6. Vista de componentes y conectores.](<../../docs/05-arquitectura/diagramas/componentes.png>)

## C. Vista de modelado

La Fig. 7 representa el comportamiento de la operación central del negocio, el cambio de estado de un incidente, desde la petición HTTP hasta el `COMMIT` o el `ROLLBACK`, junto con el ciclo de vida que la base de datos hace cumplir.

![Fig. 7. Vista de modelado: cambio de estado y ciclo de vida del incidente.](<../../docs/05-arquitectura/diagramas/modelado.png>)

# IX. Conclusiones

- Modelar el negocio antes de programar fue decisivo. Distinguir *reporte* de *incidente* y reconocer su relación muchos a muchos evitó duplicados y permitió medir cuántas personas respaldan cada problema.
- Llevar la lógica a la base de datos dio garantías que el backend solo no ofrece. Las transacciones con `ROLLBACK` impiden estados a medias, y los permisos sobre procedimientos impiden cambiar un estado sin dejar historial, incluso a un administrador.
- Los roles y la validación en dos capas (perfil en la API y nueva validación en procedimientos y triggers) hacen que una regla no dependa de un solo punto de control.
- Los índices deben justificarse con las consultas reales y comprobarse con `EXPLAIN`. Un índice compuesto bien elegido sirvió además como índice de una clave foránea.
- Automatizar las pruebas (SQL, HTTP, roles y coherencia del modelo Workbench con el DDL) en un MySQL 8 limpio permitió cambiar el proyecto con seguridad hasta la entrega.
- Como trabajo futuro quedan la autenticación con contraseñas cifradas y tokens, el despliegue con HTTPS, una interfaz ciudadana y la geolocalización de reportes con validación espacial.

# Apéndice A: Backend y rutas HTTP

Backend en Python 3.11+, FastAPI y SQLAlchemy 2 con PyMySQL (`backend/app/`). Los modelos ORM están en `models.py`; las operaciones con reglas de negocio llaman a los procedimientos en modo autocommit, para que la transacción la controle MySQL. Documentación interactiva en `http://127.0.0.1:8000/docs`; instrucciones de instalación en el `README.md` y en `docs/GUIA_LOCAL.md`.

Table: Tabla X. Rutas HTTP del backend

| Método | Ruta | Perfil | Implementación |
|-------------|-------------------------------|------------------------|--------------------------------|
| GET | `/health` | público | estado del servicio |
| GET | `/categorias` | autenticado | ORM SELECT |
| POST | `/categorias` | administrador | ORM INSERT |
| PATCH | `/categorias/{id}` | administrador | ORM UPDATE |
| DELETE | `/categorias/{id}` | administrador | ORM DELETE (409 si está en uso) |
| GET | `/usuarios` | administrador | ORM SELECT |
| GET | `/usuarios/{id}` | dueño o administrador | ORM SELECT |
| GET | `/incidentes` | autenticado | ORM SELECT |
| GET | `/incidentes/{id}` | autenticado | ORM SELECT |
| POST | `/incidentes` | moderador, administrador | `CALL sp_crear_incidente` |
| GET | `/incidentes/{id}/historial` | autenticado | ORM SELECT ordenado |
| POST | `/incidentes/{id}/seguimientos` | moderador, administrador | `CALL sp_registrar_seguimiento` |
| POST | `/incidentes/{id}/estado` | moderador, administrador | `CALL sp_cambiar_estado_incidente` |
| GET | `/incidentes/{id}/total-reportes` | autenticado | `fn_total_reportes_incidente` |
| GET | `/incidentes/{id}/dias-abierto` | autenticado | `fn_dias_abierto_incidente` |
| GET | `/reportes` | autenticado (ciudadano: solo los propios) | ORM SELECT |
| GET | `/reportes/{id}` | dueño, moderador, administrador | ORM SELECT |
| POST | `/reportes` | autenticado | `CALL sp_registrar_reporte` |
| GET | `/indicadores/categorias` | autenticado | `vw_resumen_por_categoria` |
| GET | `/indicadores/pendientes` | autenticado | `vw_pendientes_por_zona` |
| GET | `/indicadores/reportes` | autenticado | `vw_incidentes_con_reportes` |

# Apéndice B: Pruebas y reproducción

Table: Tabla XI. Pruebas automatizadas

| Prueba | Qué verifica | Resultado |
|------------------------------|----------------------------------------------------|------------------|
| `tests/test_logica_negocio.sql` | 4 procedimientos, 2 funciones, 2 triggers, rollback y reglas de transición | OK |
| `tests/test_api.py` (pytest) | 10 pruebas HTTP contra MySQL real: permisos por perfil, CRUD, rutinas, historial | 10 aprobadas |
| `tests/test_roles_permisos.sh` | 15 casos permitidos y denegados de los tres roles MySQL | OK |
| `tests/test_workbench_model.py` | Tablas y vistas del `.mwb` iguales al DDL | OK |

Las pruebas SQL, HTTP y de Workbench se ejecutan automáticamente en GitHub Actions sobre un MySQL 8 limpio (`.github/workflows/sql-validation.yml`).

Para reinstalar la base completa desde cero (por ejemplo, antes de una demostración): `bash database/instalar.sh`, que ejecuta `00_reset.sql` y los scripts `01` a `07` en orden. Con `--pruebas` ejecuta además la suite SQL.

# Apéndice C: Evidencias de ejecución

Las Figs. 8 a 15 muestran la ejecución de las operaciones principales desde Swagger UI sobre la base de datos de demostración. En las capturas se ocultó la cabecera de autenticación.

En la Fig. 8, la interfaz generada por FastAPI lista las 21 rutas del Apéndice A; las protegidas muestran el candado de autenticación.

![Fig. 8. Documentación interactiva (Swagger UI) con las 21 rutas de la API.](<../../docs/evidencias/01-swagger-rutas.png>)

En la Fig. 9, el procedimiento `sp_registrar_reporte` creó el reporte 15 y su asociación con el incidente 1 en una sola transacción.

![Fig. 9. Registro de un reporte por un ciudadano (POST /reportes, 201).](<../../docs/evidencias/02-post-reporte.png>)

En la Fig. 10, `sp_crear_incidente` creó el incidente 13 en estado PENDIENTE, su historial inicial y la asociación con el reporte 4.

![Fig. 10. Alta de un incidente con la cuenta de moderador (POST /incidentes, 201).](<../../docs/evidencias/03-post-incidente.png>)

En la Fig. 11, `sp_cambiar_estado_incidente` validó la transición PENDIENTE → VERIFICADO y escribió el historial.

![Fig. 11. Cambio de estado del incidente 13 a VERIFICADO (200).](<../../docs/evidencias/04-cambio-estado.png>)

En la Fig. 12 se observan el alta (anterior nulo → 1) y el cambio 1 → 2, ambos con responsable y motivo.

![Fig. 12. Historial del incidente 13 (GET /incidentes/13/historial, 200).](<../../docs/evidencias/05-historial.png>)

La Fig. 13 muestra que el incidente 1 tiene tres reportes asociados tras el registro de la Fig. 9.

![Fig. 13. Función fn_total_reportes_incidente expuesta por HTTP (200).](<../../docs/evidencias/06-funcion-total-reportes.png>)

En la Fig. 14, la vista incluye las categorías sin incidentes, con total cero, gracias a la reunión externa izquierda.

![Fig. 14. Vista vw_resumen_por_categoria (GET /indicadores/categorias, 200).](<../../docs/evidencias/07-vistas-categorias.png>)

En la Fig. 15, la API rechaza la operación porque el perfil ciudadano no está autorizado, coherente con la Tabla II.

![Fig. 15. Intento de alta de incidente con la cuenta de ciudadano (403).](<../../docs/evidencias/08-permiso-denegado.png>)

# Referencias

[1] Oracle Corporation, “MySQL 8.0 Reference Manual,” 2026. [En línea]. Disponible en: https://dev.mysql.com/doc/refman/8.0/en/

[2] S. Ramírez, “FastAPI documentation,” 2026. [En línea]. Disponible en: https://fastapi.tiangolo.com/

[3] SQLAlchemy Project, “SQLAlchemy 2.0 documentation,” 2026. [En línea]. Disponible en: https://docs.sqlalchemy.org/en/20/

[4] R. Elmasri y S. B. Navathe, *Fundamentals of Database Systems*, 7.ª ed. Boston, MA, EE. UU.: Pearson, 2016.

[5] A. Silberschatz, H. F. Korth y S. Sudarshan, *Database System Concepts*, 7.ª ed. Nueva York, NY, EE. UU.: McGraw-Hill, 2020.

[6] P. Clements *et al.*, *Documenting Software Architectures: Views and Beyond*, 2.ª ed. Boston, MA, EE. UU.: Addison-Wesley, 2010.

[7] Universidad Nacional de Colombia, “Definición del proyecto,” Bases de Datos, 2026-II.
