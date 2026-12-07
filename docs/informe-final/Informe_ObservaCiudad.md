# Informe final de proyecto — ObservaCiudad
**Bases de Datos, Universidad Nacional de Colombia — 2026-II**  
**Profesor:** David Julián Bustos Cortés  
**Integrantes:** Juan Pablo Sánchez Ibáñez y William Daniel Bonilla Arias
**Fecha de entrega:** Lunes 14 de diciembre de 2026 

> Documento técnico en Markdown, listo para revisión y exportación. Los integrantes y la fecha corresponden a los datos actualizados por el equipo. El modelo EER editable y su imagen ya están versionados; las capturas de la demostración HTTP siguen pendientes de anexarse si se solicitan.

## 1. Introducción
La gestión de problemas urbanos puede verse afectada cuando observaciones ciudadanas sobre una misma situación se registran de manera aislada. La repetición de reportes, la falta de trazabilidad del estado y la dificultad para consultar patrones por territorio son problemas de organización de información. ObservaCiudad propone una base de datos relacional para registrar reportes, vincularlos con incidentes urbanos y consultar su seguimiento de manera estructurada.

El énfasis del proyecto es aplicar diseño conceptual, relacional y físico, normalización, álgebra relacional, SQL y programación de base de datos. Se construyó una API en Python con FastAPI y SQLAlchemy para consultar datos y consumir la lógica del negocio almacenada en MySQL.

Los datos sembrados son **ficticios**; ObservaCiudad es un prototipo académico y no sustituye canales oficiales de atención.

## 2. Descripción del negocio
**Dominio:** observatorio comunitario de situaciones urbanas: daños en vías, andenes, alumbrado, residuos y parques. **Usuarios:** ciudadano, moderador y administrador.

Un **reporte** es la observación de una persona sobre una situación en cierta ubicación. Un **incidente** representa el problema urbano que puede estar respaldado por uno o varios reportes. Un mismo reporte puede relacionarse con varios incidentes; por eso existe la relación muchos a muchos `reporte_incidente`. Las evidencias se referencian mediante URI; la categoría, la ubicación y el estado de cada incidente se almacenan mediante relaciones normalizadas.

**Procesos principales:** registro de reporte y asociación a incidente; creación de seguimientos por moderación; transición ordenada de estados; consultas por categoría, localidad, usuario e incidentes con reportes; indicadores por vistas y funciones.

**Reglas importantes:** los reportes requieren usuario activo; los seguimientos requieren moderador o administrador activo; las transiciones permitidas son `PENDIENTE → VERIFICADO → EN_SEGUIMIENTO → RESUELTO`; para resolver se exige un seguimiento verificado. Las actualizaciones de estado e inserción de historial se hacen en una sola transacción.

Los requisitos y el alcance están detallados en `docs/01-requisitos/requerimientos.md`.

## 3. Diseño conceptual, lógico y físico
### 3.1 Diseño conceptual
La representación inicial del dominio está en `docs/02-conceptual/modelo-er.md`. Entidades: `usuario`, `reporte`, `incidente`, `reporte_incidente`, `categoria`, `ubicacion`, `estado`, `evidencia`, `seguimiento` e `historial_estado`.

Las cardinalidades relevantes son:
- `usuario` 1:N `reporte`;
- `reporte` N:M `incidente` (materializada con `reporte_incidente`);
- `incidente` N:1 `categoria`, `ubicacion`, `estado`;
- `incidente` 1:N `seguimiento`, `historial_estado`;
- `reporte` 1:N `evidencia`.

### 3.2 Transformación al modelo relacional
El esquema completo, las PK/FK y dependencias funcionales están en `docs/03-logico/modelo-relacional.md`. Para las relaciones 1:N se incorporaron FK en la tabla del lado N. Para la relación N:M se creó `reporte_incidente(id_reporte, id_incidente, fecha_asociacion)`, cuya PK compuesta impide duplicación del par.

### 3.3 Normalización
**1FN:** atributos atómicos y ausencia de grupos repetitivos en una columna; múltiples reportes asociados mediante tabla puente.  
**2FN:** los atributos no clave dependen de la clave completa; la tabla puente posee `fecha_asociacion` dependiente del par.  
**3FN:** categorías y estados se representan en tablas separadas, evitando repetir sus nombres por incidente. La revisión detallada de dependencias se presenta en `docs/03-logico/modelo-relacional.md`. Es un diseño normalizado según las reglas actuales, no una prueba formal exhaustiva de todas las dependencias posibles del dominio.

### 3.4 Implementación física y Workbench
Motor **MySQL 8**, tablas **InnoDB**, cadenas **utf8mb4**, claves, FKs, restricciones `CHECK`, índices y PK compuesta. El esquema reproducible es `database/01_schema.sql`. Se implementaron **10 tablas**. El equipo incorporó el modelo editable [diagramERR.mwb](../04-fisico/diagramERR.mwb) y la imagen [diagrama ERR.png](../04-fisico/diagrama%20ERR.png). La imagen fue inspeccionada y presenta las 10 tablas y las 3 vistas. La verificación automática estructural del archivo Workbench contra los nombres de tablas del DDL está en `tests/test_workbench_model.py`; la ejecución de CI debe confirmar su resultado.

## 4. Matriz de perfiles, roles y permisos
Existen dos planos diferenciados: el perfil del usuario de negocio en `usuario.perfil` y los **roles del gestor MySQL**, implementados en `database/07_roles_permisos.sql`.

| Facultad | Ciudadano | Moderador | Administrador |
|---|:---:|:---:|:---:|
| Consultar vistas públicas de indicadores | Sí | Sí | Sí |
| Crear reporte mediante procedimiento | Sí | Sí | Sí |
| Registrar seguimiento | No | Sí | Sí |
| Cambiar estado e insertar historial | No | Sí | Sí |
| Consultar reportes/incidentes directamente en MySQL | No | Sí | Sí |
| Actualizar catálogos de categoría/ubicación | No | No | Sí |

Se crean `rol_ciudadano`, `rol_moderador`, `rol_administrador` y tres cuentas locales SQL con roles asignados, **bloqueadas por defecto** hasta que un administrador establezca credenciales. La autenticación HTTP Basic de demostración en `backend/app/security.py` es independiente de esos usuarios SQL; la aplicación conecta mediante `DATABASE_URL`. Limitación: no se debe publicar este prototipo sin reforzar la seguridad y vincular identidades a registros reales.

## 5. Consultas en álgebra relacional
Se redactaron **ocho** expresiones en álgebra relacional extendida que corresponden uno a uno a las ocho consultas SQL. Incluyen proyección, selección, producto-combinación por condición, outer join, agrupación, ordenación y anti-semijoin. Se encuentran en `docs/03-logico/algebra-relacional.md`.

**Ejemplo de la Q5 — pendientes por ubicación:**
```text
T1 = incidente ⋈_{incidente.id_estado = estado.id_estado} estado
T2 = T1 ⋈_{incidente.id_ubicacion = ubicacion.id_ubicacion} ubicacion
Q5 = π_{incidente.id_incidente, incidente.titulo, ubicacion.localidad, ubicacion.barrio}
     (σ_{estado.nombre='PENDIENTE'}(T2))
```
Se deben verificar las convenciones de álgebra relacional que el profesor desea ver (clásica versus extendida o una sintaxis específica de ReLAX). Las expresiones están documentadas, pero no se afirma ejecución directa en ReLAX.

## 6. Consultas SQL
El archivo `database/03_vistas_consultas.sql` contiene ocho consultas:
1. Número de incidentes por categoría (JOIN + agregación).
2. Localidades con mayor número de incidentes (JOIN + agregación).
3. Conteo de reportes asociados a cada incidente (LEFT JOIN + agregación).
4. Conteo de reportes por usuario (LEFT JOIN + agregación).
5. Incidentes pendientes y sus ubicaciones (JOIN).
6. Seguimientos verificados y autor (JOIN).
7. Reportes asociados a más de un incidente (JOIN + `HAVING`).
8. Incidentes sin ninguna evidencia vinculada a reportes (`NOT EXISTS`).

Se supera el mínimo de **3 JOIN** y **2 agregaciones**. Nota de precisión: Q4, aunque comentada como “ciudadanos”, no filtra por perfil; Q8 no restringe el MIME a imágenes. Los comentarios del SQL deben corregirse si se exige semántica literal distinta.

## 7. Objetos implementados en la base
### 7.1 Vistas (3)
- `vw_incidentes_con_reportes`: categoría, estado y número de reportes asociados al incidente.
- `vw_pendientes_por_zona`: incidentes pendientes agrupados por localidad y barrio.
- `vw_resumen_por_categoria`: total de incidentes por categoría, incluidas categorías sin incidentes.

### 7.2 Índices (3 explícitos)
- `idx_ubicacion_zona(localidad,barrio)`: facilita filtros por área.
- `idx_incidente_categoria_estado(id_categoria,id_estado)`: favorece filtros combinados de categoría y estado.
- `idx_historial_incidente_fecha(id_incidente,fecha_cambio)`: favorece búsqueda del historial cronológico por incidente.
Además de esos tres, MySQL crea los índices exigidos para PK/UNIQUE/FK. La justificación es por patrones de consulta; su eficacia real necesita `EXPLAIN` y métricas con volúmenes de datos representativos.

### 7.3 Procedimientos almacenados (3)
- `sp_registrar_reporte`: inserta reporte y asociación N:M en una transacción; ante error ejecuta `ROLLBACK` y `RESIGNAL`.
- `sp_cambiar_estado_incidente`: valida moderador, transición y verificación; actualiza estado e inserta historial en una transacción, con rollback.
- `sp_registrar_seguimiento`: inserta seguimiento; su trigger valida al responsable.

Se cumplen **dos** procedimientos explícitamente transaccionales.

### 7.4 Funciones (2)
- `fn_total_reportes_incidente(id)`: número de reportes asociados, devuelve NULL si no existe el incidente.
- `fn_dias_abierto_incidente(id)`: días desde creación hasta cierre o fecha actual.

### 7.5 Triggers (2)
- `trg_reporte_usuario_activo`: rechaza reporte de usuario inactivo y descripción vacía.
- `trg_seguimiento_moderador`: rechaza seguimiento de usuario sin perfil activo válido y observación vacía.

El detalle de los objetos y sus riesgos se incluye en `docs/05-arquitectura/roles-y-logica.md`, mientras que el código fuente está en `database/04_funciones.sql`, `05_triggers.sql` y `06_procedimientos.sql`.

## 8. Vistas arquitectónicas
Se entregan los tres diagramas en **`docs/05-arquitectura/vistas-arquitectonicas.md`**, en formato Mermaid versionado:

**Vista de descomposición:** módulos de documentación, API, scripts MySQL y pruebas.  
**Vista de componentes y conectores:** Swagger/HTTP → FastAPI/autorización → SQLAlchemy/PyMySQL → MySQL y sus objetos internos.  
**Vista de modelado:** diagrama de secuencia del cambio de estado desde HTTP hasta `COMMIT` o `ROLLBACK`, junto con un resumen del modelo de datos.

Los diagramas describen código real y pueden exportarse a imagen; la visualización debe revisarse al preparar el informe entregable.

## 9. Backend y rutas HTTP
El backend desarrollado en Python utiliza FastAPI y SQLAlchemy/PyMySQL. Los modelos ORM figuran en `backend/app/models.py`; la conexión está en `backend/app/db.py` y la capa HTTP en `backend/app/main.py`.

Se implementaron **19 rutas**, entre ellas:
- `GET/POST/PATCH/DELETE /categorias` (CRUD simple);
- `GET /usuarios`, `GET /incidentes`, `GET /reportes`;
- `POST /reportes` → procedimiento transaccional;
- `POST /incidentes/{id}/seguimientos` → procedimiento de seguimiento;
- `POST /incidentes/{id}/estado` → procedimiento de estado;
- `GET /incidentes/{id}/total-reportes` y `/dias-abierto` → funciones;
- `GET /indicadores/*` → vistas SQL.

El contrato completo está en `docs/06-api/endpoints.md` y la guía de pruebas manuales por Swagger en `docs/06-api/pruebas-swagger.md`. El acceso de demostración se basa en HTTP Basic solo para localhost; no debe desplegarse públicamente en este estado.

## 10. Pruebas y resultados observados
**Automatización en GitHub Actions**: workflow `.github/workflows/sql-validation.yml` con contenedor MySQL 8. Se documentó el éxito de una ejecución SQL (`47681077595`) y de una ejecución SQL + API (`47684680926`), con **7 pruebas HTTP aprobadas** y un aviso de depreciación de dependencia sin fallo. La suite SQL comprueba procedimientos, funciones, triggers, rollback, estado/historial; GitHub Actions verifica el conteo de objetos.

**Pruebas manuales locales:** se ha informado el funcionamiento de la conexión Ubuntu/MySQL/FastAPI, endpoints GET/POST de ciudadano y pruebas de otras rutas; faltan las evidencias capturadas de respuestas HTTP y consultas de historial para adjuntar al informe. No se asignan resultados que no se recibieron ni se inventan capturas.

**Limitaciones de validación:** no se probaron cargas concurrentes, rendimiento con dataset grande, las autorizaciones usando cuentas SQL desbloqueadas desde diferentes sesiones, ni un despliegue seguro de producción.

**Evidencias por incorporar (sin contraseñas visibles):**
- EER y `.mwb`: **incorporados** en `docs/04-fisico/`; falta incluir la imagen en una exportación PDF del informe si se solicita.
- Respuesta Swagger de POST reporte y GET de consulta.
- Respuesta Swagger de POST cambio de estado y consulta `historial_estado`.
- Captura del resultado de CI, sin información sensible.

## 11. Conclusiones
ObservaCiudad permitió aplicar los conceptos principales del curso: delimitación de un dominio, construcción de un diagrama entidad-relación, paso a modelo lógico con claves primarias y foráneas, normalización, materialización de relaciones N:M y definición de restricciones de integridad. Las consultas SQL y el álgebra relacional muestran cómo explotar la información desde diferentes necesidades: frecuencia por categoría, distribución territorial, asociaciones y seguimiento.

La decisión arquitectónica más importante fue mantener la lógica transaccional en MySQL. Los procedimientos de registro de reportes y cambio de estados agrupan operaciones relacionadas, aseguran rollback ante errores y evitan que un estado se actualice sin registrar su historial en el flujo previsto. La API expone las operaciones por rutas HTTP y permite demostrar su uso mediante Swagger. Como alcance futuro quedan mayor control de identidades, protección del despliegue, mejoras de consistencia geográfica y mayor evidencia empírica del comportamiento con datos reales.

## Anexos y trazabilidad de la entrega
| Exigencia del docente | Evidencia del repositorio |
|---|---|
| Introducción, negocio y alcance | Este informe, `docs/01-requisitos/requerimientos.md` |
| Modelo relacional Workbench | `docs/04-fisico/diagramERR.mwb` y `docs/04-fisico/diagrama ERR.png` |
| Matriz de roles | `docs/05-arquitectura/roles-y-logica.md` y `database/07_roles_permisos.sql` |
| Álgebra relacional | `docs/03-logico/algebra-relacional.md` |
| SQL y vistas | `database/03_vistas_consultas.sql` |
| Índices, tablas y restricciones | `database/01_schema.sql` |
| Procedimientos | `database/06_procedimientos.sql` |
| Funciones | `database/04_funciones.sql` |
| Triggers | `database/05_triggers.sql` |
| Tres vistas arquitectónicas | `docs/05-arquitectura/vistas-arquitectonicas.md` |
| Backend ORM + rutas + README | `backend/app/`, `backend/requirements.txt`, `README.md`, `docs/06-api/endpoints.md` |
| Pruebas | `tests/`, `.github/workflows/sql-validation.yml`, `docs/06-api/pruebas-swagger.md` |

**Fuente de los criterios:** `Definición del proyecto.pdf` y sílabo BD 2026-II, proporcionados en la carpeta de Google Drive del curso. La fecha del sílabo no se considera vigente según la aclaración del equipo.
