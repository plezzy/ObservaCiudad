# Lógica de negocio y matriz de acceso
## Objetos entregados
| Objeto | Propósito | Reglas |
|---|---|---|
| sp_registrar_reporte | Crea reporte y asociación N:M | Transacción y ROLLBACK ante FK inválida |
| sp_cambiar_estado_incidente | Cambia estado + inserta historial | Transacción y ROLLBACK; secuencia válida y verificación al resolver |
| sp_registrar_seguimiento | Guarda observación del moderador | Trigger controla autor y contenido |
| sp_crear_incidente | Crea incidente PENDIENTE + historial inicial + asociación opcional | Transacción y ROLLBACK; solo moderador/admin |
| fn_total_reportes_incidente | Total de observaciones por incidente | NULL para inexistente |
| fn_dias_abierto_incidente | Días desde apertura hasta hoy/cierre | NULL para inexistente |
| trg_reporte_usuario_activo | Rechaza usuarios inactivos y texto vacío | BEFORE INSERT en reporte |
| trg_seguimiento_moderador | Solo moderador/admin activo puede dar seguimiento | BEFORE INSERT en seguimiento |

## Matriz resumida SQL
| Permiso | Ciudadano | Moderador | Administrador |
|---|:---:|:---:|:---:|
| SELECT en vistas y EXECUTE de funciones | Sí | Sí | Sí |
| EXECUTE registrar reporte | Sí | Sí | Sí |
| EXECUTE registrar seguimiento | No | Sí | Sí |
| EXECUTE cambiar estado | No | Sí | Sí |
| EXECUTE crear incidente | No | Sí | Sí |
| SELECT historial_estado | No | Sí | Sí |
| SELECT directo reportes/incidentes | No | Sí | Sí |
| Modificar catálogos de categoría y ubicación | No | No | Sí |
| UPDATE directo incidente.estado | No | No | No |

Las cuentas `obs_ciudadano@localhost`, `obs_moderador@localhost` y `obs_administrador@localhost` se crean BLOQUEADAS y se les asignan roles de BD; el administrador local configura contraseñas fuera de Git y las desbloquea. No son equivalentes a los perfiles del dominio (columna `usuario.perfil`).

## Limitaciones de seguridad a resolver en backend
- Las rutinas reciben `id_usuario` / `id_responsable` como argumentos. Sin autenticación de API que vincule una sesión con ese identificador, es posible suplantar usuarios dentro del dominio. **No desplegar públicamente así**.
- Las rutinas están definidas con `SQL SECURITY DEFINER`; instalar con un DEFINER dedicado de privilegios mínimos en despliegues reales.
- Los cambios de estado hechos por un administrador con privilegios directos fuera de las rutinas no están auditados automáticamente; los roles publicados no tienen ese UPDATE.
- No implementar automáticamente seguimiento oficial ni validar observaciones reales basándose en datos ficticios.

## Pruebas
`tests/test_logica_negocio.sql` verifica casos positivos, integridad, rollback, triggers y funciones en una BD **desechable**. Esta suite ya se ejecutó con resultado exitoso en CI MySQL 8; la evidencia se relaciona en `docs/05-arquitectura/auditoria-rubrica.md`. `tests/test_roles_permisos.sh` verifica la matriz con las cuentas reales (15 casos permitidos y denegados). La autenticación de producción queda fuera del alcance.
