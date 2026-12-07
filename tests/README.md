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

### Evidencia y límites
- GitHub Actions ejecutó con éxito la suite SQL sobre MySQL 8; ver la auditoría en `docs/05-arquitectura/auditoria-rubrica.md`.
- La suite HTTP de `tests/test_api.py` pasó 7/7 pruebas en CI.
- `tests/test_workbench_model.py` comprueba que el modelo EER contiene los nombres de las 10 tablas del DDL y que existe la imagen PNG. Revisar el estado del workflow de cierre antes de afirmar que la comparación está validada.
- Las pruebas de MySQL se deben ejecutar sobre una base desechable y no sustituyen controles de seguridad para producción.
