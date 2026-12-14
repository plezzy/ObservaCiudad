# Modelo físico

![Modelo físico en Workbench](diagrama-ERR.png)

La evolución conceptual → lógico → físico de la relación reporte–incidente está en [evolucion-modelo.png](evolucion-modelo.png) (generada con `python3 docs/04-fisico/evolucion_modelo.py docs/04-fisico/evolucion-modelo.png`).

Motor MySQL 8.0.16+ con InnoDB, colación utf8mb4_0900_ai_ci. Script base en `database/01_schema.sql`.

- PK enteras AUTO_INCREMENT, salvo PK compuesta en `reporte_incidente`.
- FK protegen integridad referencial; cascadas solo en evidencia/reporte_incidente al eliminar reporte.
- CHECK para latitud, longitud, par de coordenadas y fechas de incidente.
- Tres índices adicionales orientados a filtros por zona, categoría/estado e historial cronológico.
- El modelo **ya está incorporado**: `diagramERR.mwb` (editable en Workbench) y `diagrama-ERR.png` (captura del EER). La imagen contiene visualmente 10 tablas y 3 vistas. El archivo `.mwb` es un ZIP/XML de Workbench. Se inspeccionó su contenido: diez tablas con nombres idénticos al DDL, tres vistas (`vw_incidentes_con_reportes`, `vw_pendientes_por_zona`, `vw_resumen_por_categoria`) y esquema `observaciudad`. También contiene un esquema vacío por defecto `mydb`, que no se representa como tabla adicional. La prueba `tests/test_workbench_model.py` contrasta las tablas y vistas con el DDL y verifica la imagen PNG.
- Verificación del EER: 10 tablas, PK y FK, la PK compuesta de `reporte_incidente`, cardinalidades 1:N y N:M y tipos/relaciones compatibles con el esquema SQL. 
- Para evolución del esquema, evitar ejecutar el DDL sobre bases con datos sin migraciones controladas.

## Orden de ejecución
`bash database/instalar.sh` ejecuta todo en orden: `00_reset.sql` (borra la base de demo), `01_schema.sql`, `02_datos.sql`, `03_vistas_consultas.sql`, `04_funciones.sql`, `05_triggers.sql`, `06_procedimientos.sql` y `07_roles_permisos.sql`.

Los scripts SQL y el backend se validaron en GitHub Actions con MySQL 8; además, el equipo comprobó su ejecución local en Ubuntu. Las semillas son ficticias y no idempotentes; para repetir la carga se ejecuta antes `00_reset.sql`. La validación del modelo `.mwb` se ejecuta por separado en CI.
