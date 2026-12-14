# Pruebas funcionales desde Swagger — ObservaCiudad

Guía de demostración local en `http://127.0.0.1:8000/docs`, basada en `backend/app/main.py`, `database/02_datos.sql` y `database/06_procedimientos.sql`.

> Usar **únicamente una base de datos de prueba**. Estas operaciones modifican los datos: crean seguimientos, cambian estados y crean/eliminan categorías. No volver a ejecutar los scripts de creación o semillas para repetir una prueba. No se incluyen contraseñas ni se deben guardar en capturas.

## Preparación
1. MySQL activo y API levantada desde Ubuntu con `python -m uvicorn backend.app.main:app --reload`.
2. Tres cuentas de demostración exportadas como variables: `DEMO_CITIZEN_*` (ID 1), `DEMO_MODERATOR_*` (ID 9) y `DEMO_ADMIN_*` (ID 10). Los usuarios del dominio son ficticios; esto **no** son las credenciales SQL de `obs_api_local`.
3. Visitar `/docs`. En cada endpoint desplegar la operación, hacer clic en **Try it out**, completar parámetros/cuerpo y pulsar **Execute**. El código de respuesta y el cuerpo aparecerán más abajo.
4. Para **cambiar de perfil**: botón **Authorize**, cerrar sesión mediante **Logout** y volver a ingresar el nombre y contraseña Basic correspondientes. Si Swagger conserva autenticación, comprobar qué usuario responde `GET /usuarios/{id}` antes de ejecutar una operación con efecto.

## A. Ciudadano — ya probado manualmente
- `GET /categorias`: 200 y lista de categorías.
- `GET /incidentes`: 200, lista de incidentes.
- `POST /reportes` (requiere autenticación ciudadano), ejemplo:

```json
{"id_ubicacion":1,"descripcion":"Reporte manual desde Swagger de prueba","id_incidente":1}
```

- Esperado **201**, `{"id_reporte":N,"resultado":"creado"}`. Guardar el `id_reporte` devuelto; al repetir se crea otro reporte.
- `GET /reportes/{reporte_id}`: **200** si el reporte es del ciudadano autenticado.
- `GET /incidentes/1/total-reportes`: **200**; total **aumenta** al crear un reporte asociado al incidente 1; no esperar siempre el valor original 2.
- Prueba negativa opcional: `POST /incidentes/1/seguimientos` como ciudadano debe devolver **403**.

## B. Moderador — prueba siguiente
Autenticarse como usuario `DEMO_MODERATOR_USERNAME` con la contraseña `DEMO_MODERATOR_PASSWORD`.

### B1. Ver estado inicial
Ejecutar `GET /incidentes/1`. En la semilla original, `id_estado=1` (`PENDIENTE`). Si ya cambiaste este incidente, **no reinicies la base**: elige otro incidente cuyo estado actual coincida con el punto de partida y sustituye su ID en las rutas.

Catálogo de estados de la semilla:
- 1 = PENDIENTE
- 2 = VERIFICADO
- 3 = EN_SEGUIMIENTO
- 4 = RESUELTO

### B2. Registrar un seguimiento verificado
`POST /incidentes/1/seguimientos`:

```json
{"observacion":"Visita de inspeccion realizada. Evidencia verificada para demostracion.","verificado":true}
```

**201** y `id_seguimiento` nuevo. El campo `verificado=true` es necesario para que el procedimiento permita pasar después a RESUELTO.

### B3. Cambiar el estado con historial
`POST /incidentes/1/estado` con:

```json
{"id_estado_nuevo":2,"motivo":"Reporte comprobado por moderacion"}
```

Esperado **200**. Confirmar con `GET /incidentes/1` que `id_estado=2`.

Repetir el mismo endpoint con:

```json
{"id_estado_nuevo":3,"motivo":"Se abre seguimiento comunitario"}
```

Esperado **200**, `id_estado=3`.

Y finalmente:

```json
{"id_estado_nuevo":4,"motivo":"Solucion verificada en inspeccion"}
```

Esperado **200**, `id_estado=4` y `fecha_cierre` no nula en `GET /incidentes/1`.

**Importante:** estas transiciones son estrictas y no son idempotentes. No reenvíes la misma transición después de recibir un 200; una segunda ejecución devuelve un error de negocio.

### B4. Verificar la atomicidad con SQL (segunda terminal Ubuntu)

```bash
sudo mysql observaciudad -e "SELECT id_incidente,id_estado,fecha_cierre FROM incidente WHERE id_incidente=1;"
sudo mysql observaciudad -e "SELECT id_estado_anterior,id_estado_nuevo,id_usuario_responsable,motivo FROM historial_estado WHERE id_incidente=1 ORDER BY id_historial;"
sudo mysql observaciudad -e "SELECT id_usuario,observacion,verificado FROM seguimiento WHERE id_incidente=1 ORDER BY id_seguimiento DESC LIMIT 3;"
```

Con la semilla actual, el historial empieza con la fila de alta `NULL→1` y después contendrá `1→2`, `2→3`, `3→4`, cada una atribuible al usuario moderador (ID 9). También puede consultarse por HTTP con `GET /incidentes/1/historial`.

### B5. Pruebas negativas (sin cambiar datos)
- Con otro incidente que siga `PENDIENTE`, intentar directamente `id_estado_nuevo=4`: error de negocio HTTP **400**; confirmar que `id_estado` e historial no se modificaron.
- Como ciudadano, intentar el mismo endpoint: **403**, por control de rol en FastAPI.
- Si al ejecutar la transición final devuelve HTTP 400, verificar que exista al menos un seguimiento `verificado=true` del incidente y que el estado anterior sea 3.
- El error HTTP 400 no incluye detalles SQL internos por diseño; revisar logs de FastAPI para depurar sin compartir secretos.

## C. Administrador — CRUD de catálogo
Cerrar la sesión de Swagger e iniciar como `DEMO_ADMIN_USERNAME`.

1. `GET /usuarios` → **200** con usuarios.
2. `POST /categorias` con:

```json
{"nombre":"Categoria temporal prueba Swagger","descripcion":"Registro temporal para verificar CRUD"}
```

   Esperado **201**. Anotar `id_categoria` retornado (no asumir un número fijo).
3. `PATCH /categorias/{categoria_id}` con el ID del paso anterior y:

```json
{"nombre":"Categoria temporal actualizada"}
```

   Esperado **200** y el nombre actualizado.
4. `GET /categorias` → **200**, confirmar categoría temporal.
5. `DELETE /categorias/{categoria_id}` con la categoría temporal creada → **200** y `{"eliminada":N}`.
6. `GET /categorias` → confirmar que desapareció.

**No eliminar categorías de semilla referenciadas por incidentes.** Una FK puede impedirlo (respuesta 409); eso es comportamiento correcto del esquema, no un error en el backend.

## D. Funciones, vistas y lectura pública autenticada
Con cualquiera de los tres perfiles:
- `GET /incidentes/1/total-reportes` → **200** y contador, que incluye reportes creados en A.
- `GET /incidentes/1/dias-abierto` → **200** y entero no negativo para un incidente existente.
- `GET /indicadores/categorias` → **200**, datos de `vw_resumen_por_categoria`.
- `GET /indicadores/pendientes` → **200**, datos de `vw_pendientes_por_zona`.
- `GET /indicadores/reportes` → **200**, datos de `vw_incidentes_con_reportes`.

## E. Registro de evidencias para sustentación

| Caso | Rol | Operación | Resultado esperado | Resultado real |
|---|---|---|---|---|
| A1 | Ciudadano | GET /categorias | 200 | Por registrar |
| A2 | Ciudadano | POST /reportes | 201 | Por registrar |
| B1 | Moderador | POST /seguimientos | 201 | Por registrar |
| B2 | Moderador | PENDIENTE → VERIFICADO | 200 | Por registrar |
| B3 | Moderador | VERIFICADO → EN_SEGUIMIENTO | 200 | Por registrar |
| B4 | Moderador | EN_SEGUIMIENTO → RESUELTO | 200 | Por registrar |
| B5 | Moderador | Transición inválida | 400, sin cambios | Por registrar |
| C1 | Administrador | Crear/modificar/eliminar categoría | 201/200/200 | Por registrar |
| D1 | Autenticado | Funciones y vistas | 200 | Por registrar |
| S1 | Ciudadano | Intentar seguimiento | 403 | Por registrar |

No se afirma que los resultados manuales hayan sido observados hasta llenar esta tabla. Las pruebas automatizadas existentes: `tests/test_api.py` y `tests/test_logica_negocio.sql`.

## Solución rápida de errores
- **401**: falta autorizar en Swagger o las credenciales `DEMO_*` no coinciden.
- **403**: el perfil no puede ejecutar esa ruta; comprobar si aún estás autenticado como ciudadano.
- **400** en procedimientos: revisar ID, estado anterior, seguimiento verificado y mensajes en la terminal de FastAPI.
- **404**: identificador inexistente.
- **409** en CRUD de categoría: usualmente restricción de integridad o duplicidad.
- **422**: parámetros o JSON no cumplen con el esquema de FastAPI.
- **500**: revisar logs de Uvicorn y estado de MySQL.

No usar estas credenciales Basic fuera de `127.0.0.1` ni tratar los reportes ficticios como datos reales.

## Alta de incidente con historial (moderador)
1. Autorizar en Swagger con la cuenta de moderador.
2. `POST /incidentes` con `{"titulo": "Sumidero tapado", "descripcion": "Encharcamiento en la esquina", "id_categoria": 8, "id_ubicacion": 3, "id_reporte": 4}` → **201** con `id_incidente`.
3. `GET /incidentes/{id}/historial` → una fila `id_estado_anterior = null`, `id_estado_nuevo = 1`.
4. `GET /incidentes/{id}/total-reportes` → `1`.
5. Repetir con `"id_reporte": 999999` → **409** y ningún incidente nuevo (rollback de `sp_crear_incidente`).
6. Con la cuenta de ciudadano, `POST /incidentes` → **403**.
