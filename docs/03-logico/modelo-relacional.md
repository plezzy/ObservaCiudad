# Modelo lógico relacional y normalización
Convención: PK (clave primaria), FK (clave foránea), UQ (única).

- USUARIO(id_usuario PK, nombre, correo UQ, perfil, fecha_registro, activo)
- CATEGORIA(id_categoria PK, nombre UQ, descripcion)
- UBICACION(id_ubicacion PK, localidad, barrio, direccion_referencia, latitud, longitud)
- ESTADO(id_estado PK, nombre UQ, descripcion)
- INCIDENTE(id_incidente PK, titulo, descripcion, id_categoria FK, id_ubicacion FK, id_estado FK, fecha_creacion, fecha_cierre)
- REPORTE(id_reporte PK, id_usuario FK, descripcion, fecha_reporte, id_ubicacion FK)
- REPORTE_INCIDENTE(id_reporte PK/FK, id_incidente PK/FK, fecha_asociacion)
- EVIDENCIA(id_evidencia PK, id_reporte FK, uri_archivo, tipo_mime, descripcion, fecha_carga)
- HISTORIAL_ESTADO(id_historial PK, id_incidente FK, id_estado_anterior FK opcional, id_estado_nuevo FK, id_usuario_responsable FK, fecha_cambio, motivo)
- SEGUIMIENTO(id_seguimiento PK, id_incidente FK, id_usuario FK, observacion, fecha_seguimiento, verificado)

## Transformación del ER
- Las relaciones 1:N se materializan con FK en el lado muchos.
- La relación N:M REPORTE↔INCIDENTE se transforma en REPORTE_INCIDENTE con PK compuesta.

## Dependencias funcionales
- id_usuario → nombre, correo, perfil, fecha_registro, activo.
- id_incidente → titulo, descripcion, id_categoria, id_ubicacion, id_estado, fecha_creacion, fecha_cierre.
- id_reporte → id_usuario, descripcion, fecha_reporte, id_ubicacion.
- (id_reporte, id_incidente) → fecha_asociacion.
- Cada ID identificador determina los atributos no clave de su tabla.

## Normalización
- 1FN: valores atómicos; los múltiples reportes e incidentes se separan en tabla puente.
- 2FN: en la única clave primaria compuesta, fecha_asociacion depende del par completo.
- 3FN: catálogos categoría y estado están separados; no se repiten sus nombres en incidente. Los atributos no clave dependen de la clave y no de otro atributo no clave bajo las reglas definidas.
- Los campos localidad y barrio son texto: esta versión no garantiza el catálogo oficial ni la dependencia barrio→localidad; se debe revisar si se incorpora un catálogo territorial.

## Observación
La normalización es análisis del dominio, no un certificado automático. La implementación física debe contrastarse con estas dependencias y las reglas de negocio.
