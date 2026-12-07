# Auditoría contra «Definición del proyecto.pdf» y sílabo 2026-II
Fecha de revisión documental: 2026-12-06.

**Evidencia API:** GitHub Actions `47684680926`: paso HTTP exitoso, `7 passed, 1 warning`; también pasó toda la suite SQL. El warning corresponde a depreciación de dependencias del TestClient, no a fallo de prueba. Esta matriz diferencia **código publicado** y **ejecución validada**.

**Evidencia:** GitHub Actions, workflow `Validacion SQL MySQL 8`, ejecución `47681077595`, commit `c407c771` — resultado **SUCCESS**. Pasaron las etapas de creación del esquema, carga de datos, instalación de funciones, triggers, procedimientos y roles, suite transaccional y verificaciones de objetos. Logs: `OK: funciones, 2 triggers, 3 procedimientos y casos transaccionales`. El entorno fue un servicio MySQL 8 efímero, no un despliegue de producción.

| Requisito | Mínimo de la rúbrica | Código / documentación presente | Prueba MySQL |
|---|---|---|---|
| Tablas | 8 y una N:M | 10; reporte_incidente N:M | Aprobado en CI MySQL 8 |
| Registros | 10 por tabla principal | 10+ en usuario, ubicación, incidente, reporte, evidencia, seguimiento; catálogos menores | Carga correcta en CI; no se comprueba mínimo por tabla automáticamente |
| Vistas | 3 | 3 en 03_vistas_consultas.sql | Aprobado en CI MySQL 8 |
| Consultas SQL | 8, al menos 3 JOIN y 2 agregación | 8 en 03_vistas_consultas.sql | Aprobado en CI MySQL 8 |
| Índices | 3 justificados | 3 explícitos en 01_schema.sql | DDL aprobado; conteo explícito no automatizado |
| Roles SQL + usuarios | 3 | 3 roles, 3 cuentas SQL bloqueadas y asociadas en 07_roles_permisos.sql | Creación y SHOW GRANTS aprobados; pruebas de denegación pendientes |
| Procedimientos | 3, >=2 transaccionales con rollback | 3 en 06_procedimientos.sql; 2 con START TRANSACTION/ROLLBACK | Aprobado en CI MySQL 8 |
| Funciones | 2 | 2 en 04_funciones.sql | Aprobado en CI MySQL 8 |
| Triggers | 2 | 2 en 05_triggers.sql | Aprobado en CI MySQL 8 |
| Rutas HTTP | 10, CRUD + rutinas | 19 rutas FastAPI, modelos ORM SQLAlchemy, CRUD de categorías y consumo de SP/funciones/vistas | 7 pruebas HTTP aprobadas en CI MySQL 8 |

## Entregables documentales
- Introducción y negocio: borrador de requisitos, falta informe formal.
- Modelo relacional en Workbench: **incorporados** `docs/04-fisico/diagramERR.mwb` y `docs/04-fisico/diagrama ERR.png`; el PNG muestra las 10 tablas y 3 vistas. La estructura XML del MWB fue inspeccionada directamente: contiene exactamente las 10 tablas (`usuario`, `reporte`, `incidente`, `reporte_incidente`, `evidencia`, `seguimiento`, `categoria`, `ubicacion`, `estado`, `historial_estado`), las 3 vistas y el esquema `observaciudad`. También incluye el esquema vacío predeterminado `mydb`, sin tablas adicionales. Se versionó la prueba reproducible `tests/test_workbench_model.py`; revisar su ejecución en GitHub Actions.
- Matriz perfiles/roles: elaborada en `roles-y-logica.md`, resta validar permisos reales.
- Álgebra relacional: ocho expresiones redactadas en `docs/03-logico/algebra-relacional.md`; convención extendida pendiente de aprobación del docente.
- Consultas SQL: 8 redactadas.
- Vistas/índices/funciones/triggers/procedimientos: código y explicaciones desarrolladas en `docs/informe-final/Informe_ObservaCiudad.md`.
- Vistas arquitectónicas: descomposición, componentes/conectores y modelado disponibles en Mermaid en `docs/05-arquitectura/vistas-arquitectonicas.md`; pendiente revisión visual y exportación a imágenes si se requieren.
- Conclusiones: redactadas en `docs/informe-final/Informe_ObservaCiudad.md`, pendiente revisión del equipo.
- Backend ORM + README: implementado, con 19 rutas y `docs/GUIA_LOCAL.md`. Faltan pruebas locales en Windows y reforzar seguridad antes de uso fuera de demo.

## Secuencia seguida
1. Identificación de problemática social y objetivos.
2. Requerimientos y reglas de negocio.
3. Diagrama ER conceptual en Mermaid.
4. Esquema relacional, claves, N:M y normalización a 3FN.
5. DDL físico MySQL y datos ficticios.
6. Vistas, índices y consultas SQL.
7. Procedimientos, funciones, triggers, roles y pruebas SQL **ejecutadas en CI MySQL 8**.
8. Backend FastAPI + ORM y 19 rutas: probado sobre MySQL 8 efímero en CI (ejecución `47684680926`, 7/7 pruebas HTTP).
9. Álgebra relacional, tres vistas arquitectónicas e informe consolidados como archivos Markdown versionados.
10. EER MWB y captura PNG incorporados en `docs/04-fisico/`.
11. Pendientes: capturas de Swagger/historial (si se requieren), verificar notación de álgebra relacional del docente y preparar exportación del informe/sustentación.

## Riesgos críticos
1. **Ejecución acotada:** la suite pasó en contenedor MySQL 8 de GitHub Actions, pero no demuestra compatibilidad en todas las instalaciones ni cubre concurrencia o penetración.
2. **Identidad suplantable:** las rutinas `SQL SECURITY DEFINER` aceptan IDs del dominio; el backend debe autenticar, autorizar y asociar la cuenta al ID real.
3. **Integridad de estado:** solo las rutinas mantienen historial atómico; los roles no reciben UPDATE directo de incidente, pero una cuenta privilegiada podría saltarse esa restricción.
4. **Datos:** las asociaciones N:M entre zonas distintas requieren control de calidad y moderación.
5. **Rúbrica:** ORM Python, 19 rutas HTTP, tres vistas arquitectónicas Mermaid y modelo Workbench incorporados. La revisión de diagramas y del informe corresponde al cierre documental.
6. El sílabo menciona grupos de 3–4 y una fecha desactualizada. El equipo trabaja con dos integrantes y actualizó el informe con entrega el **14 de diciembre de 2026**; confirmar que el docente acepta el grupo de dos y esa fecha.
