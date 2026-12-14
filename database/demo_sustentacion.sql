-- =====================================================================
-- DEMOSTRACIÓN PARA LA SUSTENTACIÓN EN MYSQL WORKBENCH — ObservaCiudad
-- =====================================================================
-- Cómo usarlo en Workbench:
--   * NO ejecutar todo de una vez (rayo grande): algunos bloques provocan
--     errores A PROPÓSITO para demostrar triggers y ROLLBACK, y Workbench
--     se detiene en el primer error.
--   * Ejecutar cada bloque seleccionándolo y pulsando Ctrl+Shift+Enter
--     (ejecutar selección), o cada sentencia con Ctrl+Enter.
--   * Usar una base recién instalada (bash database/instalar.sh o los
--     scripts 00_reset.sql … 07_roles_permisos.sql). El script cambia datos:
--     al terminar, reinstalar para volver al estado inicial.
-- No se ejecuta en instalar.sh ni en CI (su nombre no empieza por 0).
USE observaciudad;

-- ---------------------------------------------------------------------
-- 0. ¿La base está actualizada? Debe devolver 4 | 16 | 10.
--    Si no, reinstalar con 00_reset.sql y 01 … 07.
-- ---------------------------------------------------------------------
SELECT
  (SELECT COUNT(*) FROM information_schema.ROUTINES
    WHERE ROUTINE_SCHEMA = 'observaciudad' AND ROUTINE_TYPE = 'PROCEDURE') AS procedimientos,
  (SELECT COUNT(*) FROM historial_estado) AS filas_historial,
  (SELECT COUNT(*) FROM categoria)        AS categorias;

-- ---------------------------------------------------------------------
-- 1. ESTRUCTURA: tablas, vistas, columnas, claves e índices
-- ---------------------------------------------------------------------
SHOW FULL TABLES;                         -- 10 BASE TABLE + 3 VIEW
DESCRIBE incidente;                       -- tipos, NULL, claves
SHOW CREATE TABLE reporte_incidente;      -- tabla N:M: PK compuesta y dos FK
SHOW INDEX FROM incidente;                -- PK, índices de FK e idx_incidente_categoria_estado

-- Todas las claves foráneas del esquema
SELECT TABLE_NAME, CONSTRAINT_NAME, COLUMN_NAME,
       REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'observaciudad' AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME;

-- Inventario de objetos: vistas, procedimientos, funciones y triggers
SELECT 'VISTA' AS tipo, TABLE_NAME AS nombre FROM information_schema.VIEWS
 WHERE TABLE_SCHEMA = 'observaciudad'
UNION ALL
SELECT ROUTINE_TYPE, ROUTINE_NAME FROM information_schema.ROUTINES
 WHERE ROUTINE_SCHEMA = 'observaciudad'
UNION ALL
SELECT 'TRIGGER', CONCAT(TRIGGER_NAME, ' (', ACTION_TIMING, ' ', EVENT_MANIPULATION, ' ON ', EVENT_OBJECT_TABLE, ')')
  FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'observaciudad';

-- ---------------------------------------------------------------------
-- 2. DATOS DE PRUEBA: filas por tabla (10 o más en las principales)
-- ---------------------------------------------------------------------
SELECT 'usuario' AS tabla, COUNT(*) AS filas FROM usuario
UNION ALL SELECT 'categoria', COUNT(*) FROM categoria
UNION ALL SELECT 'ubicacion', COUNT(*) FROM ubicacion
UNION ALL SELECT 'estado', COUNT(*) FROM estado
UNION ALL SELECT 'incidente', COUNT(*) FROM incidente
UNION ALL SELECT 'reporte', COUNT(*) FROM reporte
UNION ALL SELECT 'reporte_incidente', COUNT(*) FROM reporte_incidente
UNION ALL SELECT 'evidencia', COUNT(*) FROM evidencia
UNION ALL SELECT 'seguimiento', COUNT(*) FROM seguimiento
UNION ALL SELECT 'historial_estado', COUNT(*) FROM historial_estado;

-- ---------------------------------------------------------------------
-- 3. VISTAS (las 8 consultas completas están en 03_vistas_consultas.sql)
-- ---------------------------------------------------------------------
SELECT * FROM vw_resumen_por_categoria;   -- incluye categorías con 0 (LEFT JOIN)
SELECT * FROM vw_pendientes_por_zona;
SELECT * FROM vw_incidentes_con_reportes;

-- Ejemplo de consulta con JOIN y agregación (Q7: reportes asociados a más de un incidente)
SELECT r.id_reporte, COUNT(*) AS incidentes
FROM reporte r JOIN reporte_incidente ri ON r.id_reporte = ri.id_reporte
GROUP BY r.id_reporte HAVING COUNT(*) > 1;

-- ---------------------------------------------------------------------
-- 4. FUNCIONES
-- ---------------------------------------------------------------------
SELECT id_incidente, titulo,
       fn_total_reportes_incidente(id_incidente) AS reportes,
       fn_dias_abierto_incidente(id_incidente)   AS dias_abierto
FROM incidente;

-- ---------------------------------------------------------------------
-- 5. PROCEDIMIENTO TRANSACCIONAL: registrar reporte + asociación
-- ---------------------------------------------------------------------
-- 5a. Caso correcto: el ciudadano 1 reporta sobre el incidente 1
SELECT COUNT(*) AS reportes_antes FROM reporte;
CALL sp_registrar_reporte(1, 1, 'Reporte creado en la sustentación', 1, @id_reporte);
SELECT @id_reporte AS id_reporte_creado;
SELECT * FROM reporte_incidente WHERE id_reporte = @id_reporte;   -- asociación creada

-- 5b. ROLLBACK: el incidente 9999 no existe. El reporte se inserta, la FK
--     falla en el segundo INSERT y el handler hace ROLLBACK de todo.
SELECT COUNT(*) AS reportes_antes FROM reporte;
CALL sp_registrar_reporte(1, 1, 'Este reporte debe revertirse', 9999, @id_fallido);  -- ERROR esperado
SELECT COUNT(*) AS reportes_despues FROM reporte;                                    -- mismo número

-- ---------------------------------------------------------------------
-- 6. CICLO DE VIDA: crear incidente, cambiar estado, historial
-- ---------------------------------------------------------------------
-- 6a. La moderadora (9) crea un incidente asociado al reporte 4
CALL sp_crear_incidente('Sumidero tapado', 'Encharcamiento en la esquina', 8, 3, 9, 4, @id_incidente);
SELECT @id_incidente AS id_incidente_creado;
SELECT * FROM historial_estado WHERE id_incidente = @id_incidente;  -- alta: NULL -> 1

-- 6b. PENDIENTE -> VERIFICADO (transición válida)
CALL sp_cambiar_estado_incidente(@id_incidente, 2, 9, 'Verificado en visita');
SELECT i.id_incidente, e.nombre AS estado_actual
FROM incidente i JOIN estado e ON e.id_estado = i.id_estado
WHERE i.id_incidente = @id_incidente;
SELECT h.fecha_cambio, ea.nombre AS anterior, en.nombre AS nuevo, u.nombre AS responsable, h.motivo
FROM historial_estado h
LEFT JOIN estado ea ON ea.id_estado = h.id_estado_anterior
JOIN estado en ON en.id_estado = h.id_estado_nuevo
JOIN usuario u ON u.id_usuario = h.id_usuario_responsable
WHERE h.id_incidente = @id_incidente ORDER BY h.fecha_cambio, h.id_historial;

-- 6c. Transición inválida: VERIFICADO -> RESUELTO (se salta EN_SEGUIMIENTO)
CALL sp_cambiar_estado_incidente(@id_incidente, 4, 9, 'Intento de saltar estados');  -- ERROR esperado
SELECT COUNT(*) AS filas_historial FROM historial_estado WHERE id_incidente = @id_incidente;  -- sigue en 2

-- 6d. Un ciudadano no puede crear incidentes
CALL sp_crear_incidente('No autorizado', 'Prueba', 1, 1, 1, NULL, @x);               -- ERROR esperado

-- ---------------------------------------------------------------------
-- 7. TRIGGERS (insertando directamente, sin pasar por procedimientos)
-- ---------------------------------------------------------------------
-- 7a. trg_reporte_usuario_activo: descripción vacía
INSERT INTO reporte(id_usuario, id_ubicacion, descripcion) VALUES (1, 1, '   ');     -- ERROR esperado
-- 7b. trg_seguimiento_moderador: un ciudadano (usuario 1) no puede registrar seguimiento
INSERT INTO seguimiento(id_incidente, id_usuario, observacion) VALUES (1, 1, 'No permitido');  -- ERROR esperado
-- 7c. Caso válido: la moderadora sí puede
CALL sp_registrar_seguimiento(1, 9, 'Revisión en campo', TRUE, @id_seg);
SELECT @id_seg AS id_seguimiento_creado;

-- ---------------------------------------------------------------------
-- 8. ÍNDICES: plan de ejecución (también: Query > Explain Current Statement)
-- ---------------------------------------------------------------------
EXPLAIN SELECT localidad, barrio FROM ubicacion WHERE localidad = 'Suba' AND barrio = 'Niza';
EXPLAIN SELECT id_incidente FROM incidente WHERE id_categoria = 1 AND id_estado = 1;
EXPLAIN SELECT * FROM historial_estado WHERE id_incidente = 5 ORDER BY fecha_cambio;

-- ---------------------------------------------------------------------
-- 9. ROLES Y PERMISOS (también: Administration > Users and Privileges)
-- ---------------------------------------------------------------------
SHOW GRANTS FOR 'rol_ciudadano';
SHOW GRANTS FOR 'rol_moderador';
SHOW GRANTS FOR 'rol_administrador';
SHOW GRANTS FOR 'obs_ciudadano'@'localhost';             -- rol asignado a la cuenta
SELECT user, host, account_locked FROM mysql.user WHERE user LIKE 'obs\_%';

-- ---------------------------------------------------------------------
-- 10. ACID: transacción manual y nivel de aislamiento
-- ---------------------------------------------------------------------
SELECT @@transaction_isolation AS aislamiento,            -- REPEATABLE-READ
       @@innodb_flush_log_at_trx_commit AS durabilidad;    -- 1
START TRANSACTION;
UPDATE categoria SET descripcion = 'Cambio temporal' WHERE id_categoria = 1;
SELECT id_categoria, descripcion FROM categoria WHERE id_categoria = 1;  -- se ve el cambio
ROLLBACK;
SELECT id_categoria, descripcion FROM categoria WHERE id_categoria = 1;  -- valor original
