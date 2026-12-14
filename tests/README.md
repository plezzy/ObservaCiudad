# Pruebas — ObservaCiudad
Requieren MySQL 8.0.16+ local y un esquema **desechable**: modifican datos de la semilla. Desde la raíz del proyecto:

```bash
bash database/instalar.sh --pruebas                 # 00_reset + 01..07 + suite SQL
python -m pytest -q tests/test_api.py               # suite HTTP (requiere variables DEMO_* y DATABASE_URL)
MYSQL_PWD=<clave_root> bash tests/test_roles_permisos.sh   # matriz de roles MySQL
python -m unittest tests/test_workbench_model.py -v # modelo Workbench vs DDL (no necesita MySQL)
```

| Prueba | Qué verifica | Resultado esperado |
|---|---|---|
| `test_logica_negocio.sql` | 4 procedimientos (3 transaccionales con rollback), 2 funciones, 2 triggers, transiciones de estado | `OK: funciones, 2 triggers, 4 procedimientos y casos transaccionales` |
| `test_api.py` | 10 pruebas HTTP contra MySQL real: perfiles, CRUD de categoría, rutinas, historial | `10 passed` |
| `test_roles_permisos.sh` | 15 casos permitidos/denegados de `rol_ciudadano`, `rol_moderador` y `rol_administrador`; vuelve a bloquear las cuentas al terminar | `OK: matriz de roles verificada` |
| `test_workbench_model.py` | Tablas y vistas del `.mwb` iguales al DDL; PNG del EER válido | `OK` |

GitHub Actions (`.github/workflows/sql-validation.yml`) ejecuta la suite SQL, la HTTP y la de Workbench sobre un MySQL 8 limpio. La prueba de roles se ejecuta manualmente porque las cuentas son `@localhost`.
