# Cumplimiento de la rúbrica — «Definición del proyecto» 2026-II

Verificado el 14 de diciembre de 2026 sobre una instalación limpia de MySQL 8.0 (`bash database/instalar.sh --pruebas`), con la suite HTTP (`pytest`), la prueba de roles y la prueba del modelo Workbench.

| Elemento | Mínimo | ObservaCiudad | Dónde | Verificación |
|---|---|---|---|---|
| Tablas | 8, con una N:M | 10; `reporte_incidente` es N:M | `database/01_schema.sql` | CI cuenta 10 tablas |
| Registros de prueba | 10 por tabla principal | 10+ en usuario, categoría, ubicación, incidente, reporte, reporte_incidente, evidencia, seguimiento e historial_estado; `estado` es un catálogo de 4 | `database/02_datos.sql` | CI comprueba mínimos |
| Vistas | 3 | 3 | `database/03_vistas_consultas.sql` | CI cuenta 3 |
| Roles | 3, con usuarios | 3 roles asignados a 3 cuentas (bloqueadas por defecto) | `database/07_roles_permisos.sql` | `tests/test_roles_permisos.sh`: 15/15 |
| Consultas | 8 (3 con JOIN, 2 con agregación) | 8; 7 con JOIN y 5 con agregación | `database/03_vistas_consultas.sql` | se ejecutan al instalar |
| Índices | 3, justificados | 3 compuestos, justificados con `EXPLAIN` | `01_schema.sql`, informe §7.2 | CI comprueba que existen |
| Procedimientos | 3 (2 con transacción y rollback) | 4; 3 con transacción, `ROLLBACK` y `RESIGNAL` | `database/06_procedimientos.sql` | suite SQL prueba rollback |
| Funciones | 2 | 2 | `database/04_funciones.sql` | suite SQL y HTTP |
| Triggers | 2 | 2 | `database/05_triggers.sql` | suite SQL |
| Rutas HTTP | 10 (CRUD + procedimientos y funciones) | 21; CRUD de categoría, 4 procedimientos, 2 funciones, 3 vistas | `backend/app/main.py` | 10 pruebas HTTP |

## Documento

| Sección exigida | Informe final (`docs/informe-final/`) |
|---|---|
| 1. Introducción | §1 |
| 2. Descripción del negocio | §2 (actores, procesos y reglas) |
| 3. Modelo relacional en Workbench | §3, con la imagen del EER y `diagramERR.mwb` |
| 4. Matriz de perfiles | §4, con la salida de la prueba de roles |
| 5. Álgebra relacional | §5, las 8 consultas |
| 6. Consultas SQL | §6, el código de las 8 consultas |
| 7. Objetos de la BD | §7: vistas, índices con `EXPLAIN`, procedimientos, funciones y triggers con su código |
| 8. Vistas arquitectónicas | §8: descomposición, componentes y conectores, modelado |
| 9. Conclusiones | §9 |

Entregables 2 y 3 (scripts y backend con README): `database/`, `backend/`, `README.md` y `docs/GUIA_LOCAL.md`.

## Limitaciones declaradas
- Autenticación HTTP Basic de demostración: solo para uso local.
- El backend se conecta con la cuenta indicada en `DATABASE_URL`; las tres cuentas de rol demuestran los permisos del gestor y se prueban con `tests/test_roles_permisos.sh`.
- Datos ficticios; no se probaron concurrencia ni volúmenes grandes.
