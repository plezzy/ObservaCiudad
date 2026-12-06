# Pruebas pendientes

Los scripts SQL publicados no se han ejecutado en MySQL durante esta fase. Antes de marcar requisitos como validados:

1. Crear un esquema vacío ejecutando `01_schema.sql`.
2. Cargar `02_datos.sql` una sola vez y contar registros.
3. Crear tres vistas y ejecutar ocho consultas de `03_vistas_consultas.sql`.
4. Probar FK con un ID de usuario inexistente, PK compuesta duplicada y los CHECK de coordenadas.
5. Verificar consistencia entre reporte, incidente y ubicación; moderación de asociaciones N:M.
6. Registrar el resultado y versión de MySQL usada.

Se añadirá automatización y pruebas de procedimientos/HTTP en siguientes fases.
