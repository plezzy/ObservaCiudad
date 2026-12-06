# Pruebas SQL — ObservaCiudad
Requieren MySQL 8.0.16+ local y un esquema desechable. Ejecutar desde la raíz del proyecto:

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

La última prueba **modifica** el incidente #3 y escribe su historial. Se requiere una base recién sembrada; NO ejecutar en producción ni sobre datos a conservar. Los archivos 02_datos y 01_schema no son migraciones idempotentes.

## Resultados esperados
- 10 tablas y N:M reporte_incidente.
- 3 vistas, 3 índices explícitos y 8 consultas.
- 3 procedimientos; 2 con START TRANSACTION, ROLLBACK/RESIGNAL y COMMIT.
- 2 funciones y 2 triggers.
- 3 roles + 3 cuentas SQL asignadas y bloqueadas por defecto.
- Salida `OK: funciones, 2 triggers, 3 procedimientos y casos transaccionales` de la prueba.
- Revisar permisos mediante `SHOW GRANTS FOR 'rol_ciudadano';`, etc., y `SHOW GRANTS FOR 'obs_moderador'@'localhost';`.

### Estado
Pruebas **escritas, no ejecutadas en un servidor MySQL** durante esta revisión. Antes de afirmar cumplimiento funcional debe existir captura/log real con versión del servidor y resultados.
