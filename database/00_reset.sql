-- REINICIO COMPLETO de la base de demostración ObservaCiudad.
-- Borra el esquema, sus datos, rutinas y vistas, y las cuentas/roles del
-- proyecto, para volver a ejecutar 01..07 desde cero (p. ej. antes de la demo).
-- ¡Solo en un servidor local o desechable! No hay forma de deshacerlo.
DROP DATABASE IF EXISTS observaciudad;

DROP USER IF EXISTS 'obs_ciudadano'@'localhost',
                    'obs_moderador'@'localhost',
                    'obs_administrador'@'localhost';
DROP ROLE IF EXISTS 'rol_ciudadano', 'rol_moderador', 'rol_administrador';
