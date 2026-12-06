# Auditoría inicial según «Definición del proyecto.pdf» y sílabo 2026-II
Fuente: Google Drive, carpeta Bases de datos. Revisión 2026-12-06.

| Exigencia | Mínimo | Estado de archivos |
|---|---|---|
| Tablas | 8, una N:M | 10 definidas; N:M reporte_incidente |
| Registros de prueba | 10 por tabla principal | 10+ en usuario, ubicación, reporte, incidente, evidencia y seguimiento; catálogos menos de 10, historial sin datos |
| Vistas | 3 | 3 redactadas |
| Roles/usuarios SQL | 3 | 0, pendiente |
| Consultas | 8, 3 JOIN y 2 agregación | 8 redactadas |
| Índices | 3 justificados | 3 declarados y documentados |
| Procedimientos | 3, 2 con transacción y rollback | 0 |
| Funciones | 2 | 0 |
| Triggers | 2 | 0 |
| Rutas HTTP | 10 | 0 |

Ningún script está validado todavía contra un servidor MySQL real. No confundir fuente preparada con funcionalidad probada.

## Documento obligatorio
- Introducción y negocio: contenido base en requisitos, informe final pendiente.
- Modelo relacional Workbench: por generar.
- Matriz de perfiles/roles: pendiente.
- Consultas álgebra relacional: pendiente.
- Consultas SQL: redactadas.
- Objetos BD: vistas e índices redactados; otros pendientes.
- Arquitectura: vistas descomposición, componentes-conectores y modelado pendientes.
- Conclusiones: pendientes.

## Metodología coherente con materiales
Requerimientos → ER conceptual → transformación lógica → normalización → diseño físico y DDL → DML/datos → consultas → vistas/índices → transacciones/procedimientos/funciones/triggers/roles → ORM API HTTP → pruebas y documentación.

## Alertas
- El sílabo menciona grupos de 3–4; el usuario declara grupo de 2. Confirmar excepción.
- La semana del 7 de diciembre figura como entrega final: comprobar día y hora concretos.
- El dataset es simulado, no son reportes de situaciones reales.
- Se debe verificar consistencia entre estado actual e historial en la siguiente implementación.
