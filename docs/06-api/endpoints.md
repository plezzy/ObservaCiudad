# Contrato HTTP — API ObservaCiudad

La API funciona en la ruta por defecto `http://127.0.0.1:8000`, y su documentación interactiva se encuentra en `/docs`.

## Seguridad de demostración
Se utiliza HTTP Basic con tres cuentas configuradas mediante variables de entorno (ninguna contraseña en Git). El backend obtiene `id_usuario` de la configuración, no del cuerpo de una petición. **Solo entornos locales**: HTTP Basic transmite credenciales codificadas, no cifradas; no exponer por HTTP público. En producción se requieren HTTPS, hash de contraseñas, sesiones/tokens y credenciales SQL con privilegios mínimos.

## Rutas
| Método | Ruta | Rol | Implementación |
|---|---|---|---|
| GET | /health | público | disponibilidad de proceso (sin chequeo BD) |
| GET | /categorias | autenticado | ORM SELECT |
| POST | /categorias | administrador | ORM INSERT |
| PATCH | /categorias/{id} | administrador | ORM UPDATE |
| DELETE | /categorias/{id} | administrador | ORM DELETE |
| GET | /usuarios | administrador | ORM SELECT |
| GET | /usuarios/{id} | dueño/admin | ORM SELECT |
| GET | /incidentes | autenticado | ORM SELECT |
| GET | /incidentes/{id} | autenticado | ORM SELECT |
| POST | /incidentes | mod/admin | CALL sp_crear_incidente |
| GET | /incidentes/{id}/historial | autenticado | ORM SELECT ordenado por fecha |
| GET | /reportes | autenticado | ORM SELECT (filtrado por dueño para ciudadano) |
| GET | /reportes/{id} | dueño/mod/admin | ORM SELECT |
| POST | /reportes | autenticado | CALL sp_registrar_reporte |
| POST | /incidentes/{id}/seguimientos | mod/admin | CALL sp_registrar_seguimiento |
| POST | /incidentes/{id}/estado | mod/admin | CALL sp_cambiar_estado_incidente |
| GET | /incidentes/{id}/total-reportes | autenticado | fn_total_reportes_incidente |
| GET | /incidentes/{id}/dias-abierto | autenticado | fn_dias_abierto_incidente |
| GET | /indicadores/categorias | autenticado | vw_resumen_por_categoria |
| GET | /indicadores/pendientes | autenticado | vw_pendientes_por_zona |
| GET | /indicadores/reportes | autenticado | vw_incidentes_con_reportes |

## Decisiones
- Las rutinas SQL realizan transacciones/rollback y validan cambios de estado.
- La API únicamente pasa argumentos y formatea respuestas.
- Las operaciones administrativas CRUD de categoría son simples cambios de catálogo con restricciones de MySQL.
- El endpoint `/health` no confirma conexión DB; un acceso autenticado a `/categorias` sí verifica consulta MySQL.
- Las credenciales de demo deben coincidir con los usuarios de la semilla; un sistema real necesitaría cuentas y sesiones persistentes.
- El script de roles MySQL crea cuentas bloqueadas para demostrar grants. La API de demostración se conecta por `DATABASE_URL` con un usuario SQL que tenga suficientes permisos; no confundir ambos sistemas de autorización.

## Limitaciones
Son 21 rutas: CRUD completo de categoría, consultas de usuarios, incidentes, reportes e historial, cuatro procedimientos, dos funciones y tres vistas. No incluye altas ni bajas de usuarios por HTTP, y el borrado de incidentes queda excluido a propósito para no perder su historial. El backend no es apto para producción (autenticación HTTP Basic de demostración).
