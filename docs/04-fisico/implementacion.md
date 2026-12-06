# Modelo físico propuesto
Motor MySQL 8.0.16+ con InnoDB, colación utf8mb4_0900_ai_ci. Script base en `database/01_schema.sql`.

- PK enteras AUTO_INCREMENT, salvo PK compuesta en `reporte_incidente`.
- FK protegen integridad referencial; cascadas solo en evidencia/reporte_incidente al eliminar reporte.
- CHECK para latitud, longitud, par de coordenadas y fechas de incidente.
- Tres índices adicionales orientados a filtros por zona, categoría/estado e historial cronológico.
- El EER visual de MySQL Workbench y la exportación del modelo quedan pendientes de generar/validar en la herramienta.
- Para evolución del esquema, evitar ejecutar el DDL sobre bases con datos sin migraciones controladas.

## Orden de ejecución
1. `database/01_schema.sql`
2. `database/02_datos.sql`
3. `database/03_vistas_consultas.sql`

No existe evidencia de ejecución real en MySQL al publicar estos archivos. Semillas ficticias, no idempotentes.
