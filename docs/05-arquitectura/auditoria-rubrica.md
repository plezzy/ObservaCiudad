# Auditoría contra «Definición del proyecto.pdf» y sílabo 2026-II
Fecha de revisión documental: 2026-12-06. Esta matriz diferencia **código publicado** y **ejecución validada**.

| Requisito | Mínimo de la rúbrica | Código / documentación presente | Prueba MySQL |
|---|---|---|---|
| Tablas | 8 y una N:M | 10; reporte_incidente N:M | Pendiente |
| Registros | 10 por tabla principal | 10+ en usuario, ubicación, incidente, reporte, evidencia, seguimiento; catálogos menores | Pendiente |
| Vistas | 3 | 3 en 03_vistas_consultas.sql | Pendiente |
| Consultas SQL | 8, al menos 3 JOIN y 2 agregación | 8 en 03_vistas_consultas.sql | Pendiente |
| Índices | 3 justificados | 3 explícitos en 01_schema.sql | Pendiente |
| Roles SQL + usuarios | 3 | 3 roles, 3 cuentas SQL bloqueadas y asociadas en 07_roles_permisos.sql | Pendiente |
| Procedimientos | 3, >=2 transaccionales con rollback | 3 en 06_procedimientos.sql; 2 con START TRANSACTION/ROLLBACK | Pendiente |
| Funciones | 2 | 2 en 04_funciones.sql | Pendiente |
| Triggers | 2 | 2 en 05_triggers.sql | Pendiente |
| Rutas HTTP | 10, CRUD + rutinas | 0: backend pendiente | No aplica aún |

## Entregables documentales
- Introducción y negocio: borrador de requisitos, falta informe formal.
- Modelo relacional en Workbench: faltan archivo MWB/diagrama.
- Matriz perfiles/roles: elaborada en `roles-y-logica.md`, resta validar permisos reales.
- Álgebra relacional: pendiente.
- Consultas SQL: 8 redactadas.
- Vistas/índices/funciones/triggers/procedimientos: código redactado y explicación inicial.
- Vistas arquitectónicas: descomposición, componentes/conectores, modelado: pendientes.
- Conclusiones: pendientes.
- Backend ORM + README: pendiente.

## Secuencia seguida
1. Identificación de problemática social y objetivos.
2. Requerimientos y reglas de negocio.
3. Diagrama ER conceptual en Mermaid.
4. Esquema relacional, claves, N:M y normalización a 3FN.
5. DDL físico MySQL y datos ficticios.
6. Vistas, índices y consultas SQL.
7. Procedimientos, funciones, triggers, roles y pruebas SQL **redactadas**.
8. Pendientes: ejecutar/depurar en MySQL, modelos Workbench, álgebra relacional, API/ORM, arquitectura y sustentación.

## Riesgos críticos
1. **Sin MySQL real:** no afirmar que las sentencias, grants, tests o rollback funcionan hasta registrar un resultado reproducible.
2. **Identidad suplantable:** las rutinas `SQL SECURITY DEFINER` aceptan IDs del dominio; el backend debe autenticar, autorizar y asociar la cuenta al ID real.
3. **Integridad de estado:** solo las rutinas mantienen historial atómico; los roles no reciben UPDATE directo de incidente, pero una cuenta privilegiada podría saltarse esa restricción.
4. **Datos:** las asociaciones N:M entre zonas distintas requieren control de calidad y moderación.
5. **Rúbrica:** exige un ORM Java/Python, 10 rutas HTTP y documentación arquitectónica; todavía no entregados.
6. El sílabo menciona grupos de 3–4 integrantes y semana del 7 de diciembre como entrega. Confirmar la excepción de dos personas y la hora efectiva.
