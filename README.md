# ObservaCiudad

Proyecto académico de Bases de Datos — UNAL 2026-II.

Sistema de registro y análisis de reportes ciudadanos e incidentes urbanos. Los datos de demostración son ficticios; no reemplaza sistemas oficiales de reporte.

## Diseño

- `docs/01-requisitos`: alcance, reglas de negocio y requisitos.
- `docs/02-conceptual`: diagrama entidad-relación.
- `docs/03-logico`: esquema relacional y normalización.
- `docs/04-fisico`: decisiones de implementación.
- `docs/05-arquitectura`: arquitectura y auditoría de rúbrica.
- `database`: scripts de esquema, semillas, vistas y consultas.

## Ejecutar (MySQL 8.0.16+)

```bash
mysql -u root -p < database/01_schema.sql
mysql -u root -p < database/02_datos.sql
mysql -u root -p < database/03_vistas_consultas.sql
```

Los scripts son prototipo y **no han sido verificados aún en un servidor MySQL**. El script de semillas no es idempotente. No guardar credenciales en Git.

## Estado

Entrega inicial de diseño y consultas. Pendientes: procedimientos, funciones, triggers, roles, API ORM y pruebas de integración. Ver `docs/05-arquitectura/auditoria-rubrica.md`.
