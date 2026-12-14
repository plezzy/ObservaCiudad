USE observaciudad;
-- Ejecutar con cuenta administradora DESPUES de funciones, procedimientos y vistas.
-- Cuentas de ejemplo bloqueadas (sin claves ni acceso de red activo).
-- Un administrador define contraseñas robustas fuera de Git y habilita sólo
-- las cuentas que vaya a utilizar en su propia máquina.
CREATE ROLE IF NOT EXISTS 'rol_ciudadano', 'rol_moderador', 'rol_administrador';

CREATE USER IF NOT EXISTS 'obs_ciudadano'@'localhost' ACCOUNT LOCK;
CREATE USER IF NOT EXISTS 'obs_moderador'@'localhost' ACCOUNT LOCK;
CREATE USER IF NOT EXISTS 'obs_administrador'@'localhost' ACCOUNT LOCK;
-- Garantiza bloqueo también si la cuenta ya existía.
ALTER USER 'obs_ciudadano'@'localhost' ACCOUNT LOCK;
ALTER USER 'obs_moderador'@'localhost' ACCOUNT LOCK;
ALTER USER 'obs_administrador'@'localhost' ACCOUNT LOCK;

-- Ciudadano: consulta de catálogos, vistas e ingreso por rutina DEFINER.
GRANT SELECT ON observaciudad.categoria TO 'rol_ciudadano';
GRANT SELECT ON observaciudad.estado TO 'rol_ciudadano';
GRANT SELECT ON observaciudad.ubicacion TO 'rol_ciudadano';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_registrar_reporte TO 'rol_ciudadano';

-- Moderador: consulta datos necesarios y registra seguimiento/estados.
GRANT SELECT ON observaciudad.reporte TO 'rol_moderador';
GRANT SELECT ON observaciudad.incidente TO 'rol_moderador';
GRANT SELECT ON observaciudad.seguimiento TO 'rol_moderador';
GRANT SELECT ON observaciudad.categoria TO 'rol_moderador';
GRANT SELECT ON observaciudad.estado TO 'rol_moderador';
GRANT SELECT ON observaciudad.ubicacion TO 'rol_moderador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_registrar_reporte TO 'rol_moderador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_cambiar_estado_incidente TO 'rol_moderador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_registrar_seguimiento TO 'rol_moderador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_crear_incidente TO 'rol_moderador';
GRANT SELECT ON observaciudad.historial_estado TO 'rol_moderador';

-- Administrador: catálogos y reportes de operación; NO acceso directo
-- para actualizar estado del incidente eludiendo su historial.
GRANT SELECT ON observaciudad.usuario TO 'rol_administrador';
GRANT SELECT ON observaciudad.reporte TO 'rol_administrador';
GRANT SELECT ON observaciudad.incidente TO 'rol_administrador';
GRANT SELECT ON observaciudad.historial_estado TO 'rol_administrador';
GRANT SELECT ON observaciudad.seguimiento TO 'rol_administrador';
GRANT SELECT, INSERT, UPDATE ON observaciudad.categoria TO 'rol_administrador';
GRANT SELECT, INSERT, UPDATE ON observaciudad.ubicacion TO 'rol_administrador';
GRANT SELECT ON observaciudad.estado TO 'rol_administrador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_registrar_reporte TO 'rol_administrador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_cambiar_estado_incidente TO 'rol_administrador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_registrar_seguimiento TO 'rol_administrador';
GRANT EXECUTE ON PROCEDURE observaciudad.sp_crear_incidente TO 'rol_administrador';

GRANT SELECT ON observaciudad.vw_incidentes_con_reportes
  TO 'rol_ciudadano', 'rol_moderador', 'rol_administrador';
GRANT SELECT ON observaciudad.vw_pendientes_por_zona
  TO 'rol_ciudadano', 'rol_moderador', 'rol_administrador';
GRANT SELECT ON observaciudad.vw_resumen_por_categoria
  TO 'rol_ciudadano', 'rol_moderador', 'rol_administrador';
GRANT EXECUTE ON FUNCTION observaciudad.fn_total_reportes_incidente
  TO 'rol_ciudadano', 'rol_moderador', 'rol_administrador';
GRANT EXECUTE ON FUNCTION observaciudad.fn_dias_abierto_incidente
  TO 'rol_ciudadano', 'rol_moderador', 'rol_administrador';

GRANT 'rol_ciudadano' TO 'obs_ciudadano'@'localhost';
GRANT 'rol_moderador' TO 'obs_moderador'@'localhost';
GRANT 'rol_administrador' TO 'obs_administrador'@'localhost';

SET DEFAULT ROLE 'rol_ciudadano' TO 'obs_ciudadano'@'localhost';
SET DEFAULT ROLE 'rol_moderador' TO 'obs_moderador'@'localhost';
SET DEFAULT ROLE 'rol_administrador' TO 'obs_administrador'@'localhost';

-- Activacion MANUAL fuera de scripts versionados, p. ej. en MySQL local:
-- ALTER USER 'obs_ciudadano'@'localhost' IDENTIFIED BY '<CLAVE_FUERTE>' ACCOUNT UNLOCK;
-- Las cuentas SQL y los perfiles de la tabla usuario son conceptos distintos.
-- La API deberá implementar autenticación/autorización antes de confiar en un id_usuario.
