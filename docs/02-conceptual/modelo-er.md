# Modelo conceptual — ObservaCiudad

![Modelo conceptual](modelo-conceptual.png)

Notación **pata de cuervo**: dos rayas = «uno y solo uno»; círculo + pata = «cero o muchos»; círculo + raya = «cero o uno». El identificador de cada entidad está subrayado. En este nivel no hay claves foráneas ni tipos de datos.

## Entidades
| Entidad | Identificador | Atributos |
|---|---|---|
| USUARIO | id_usuario | nombre, correo, perfil, fecha_registro, activo |
| REPORTE | id_reporte | descripcion, fecha_reporte |
| INCIDENTE | id_incidente | titulo, descripcion, fecha_creacion, fecha_cierre |
| EVIDENCIA | id_evidencia | uri_archivo, tipo_mime, descripcion, fecha_carga |
| SEGUIMIENTO | id_seguimiento | observacion, fecha_seguimiento, verificado |
| CAMBIO ESTADO | id_historial | fecha_cambio, motivo |
| CATEGORIA | id_categoria | nombre, descripcion |
| UBICACION | id_ubicacion | localidad, barrio, direccion_referencia, latitud, longitud |
| ESTADO | id_estado | nombre, descripcion |

## Relaciones
| Relación | Cardinalidad |
|---|---|
| USUARIO presenta REPORTE | 1 : 0..N |
| UBICACION localiza REPORTE | 1 : 0..N |
| UBICACION localiza INCIDENTE | 1 : 0..N |
| CATEGORIA clasifica INCIDENTE | 1 : 0..N |
| ESTADO es el estado actual de INCIDENTE | 1 : 0..N |
| REPORTE describe INCIDENTE (atributo: fecha_asociacion) | **N : M** (0..N en ambos lados) |
| REPORTE adjunta EVIDENCIA | 1 : 0..N |
| INCIDENTE recibe SEGUIMIENTO | 1 : 0..N |
| USUARIO redacta SEGUIMIENTO | 1 : 0..N |
| INCIDENTE historiza CAMBIO ESTADO | 1 : 0..N |
| USUARIO registra CAMBIO ESTADO | 1 : 0..N |
| ESTADO es el estado nuevo de CAMBIO ESTADO | 1 : 0..N |
| ESTADO es el estado anterior de CAMBIO ESTADO | 0..1 : 0..N (el alta no tiene estado anterior) |

## Decisiones
- Reporte e incidente son conceptos distintos: una observación de una persona y un problema urbano consolidado. Por eso su relación es N:M.
- El cambio de estado es una entidad propia para conservar la auditoría (quién, cuándo, de qué estado a cuál y por qué).
- Las evidencias se guardan como referencia a un archivo (URI), no como binario.

El paso a tablas está en [`../03-logico/modelo-relacional.md`](../03-logico/modelo-relacional.md) y la evolución de los tres niveles en [`../04-fisico/evolucion-modelo.png`](../04-fisico/evolucion-modelo.png).

*Los archivos `modelo-conceptual.dot` y `modelo-conceptual.png` se generan con `docs/03-logico/generar_modelos.py`.*
