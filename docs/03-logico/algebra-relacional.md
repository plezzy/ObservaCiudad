# Consultas en álgebra relacional — ObservaCiudad

Basadas en **las ocho consultas SQL existentes** en `database/03_vistas_consultas.sql`. Se mantienen sus objetivos y nombres de tablas, sin inventar relaciones. Este documento utiliza álgebra relacional **extendida**: `γ` (agrupación), `⟕` (LEFT OUTER JOIN), `τ` (ordenación) y `▷` (anti-semijoin); `π`, `σ` y `⋈` pertenecen al álgebra clásica. La ordenación y las agregaciones no son operaciones del álgebra clásica. Las expresiones son notación matemática de estudio; no se afirma que todas sean sintaxis pegable directamente en ReLAX.

## Relaciones y abreviaturas
- `I=incidente`, `C=categoria`, `U=ubicacion`, `E=estado`
- `R=reporte`, `RI=reporte_incidente`, `US=usuario`, `S=seguimiento`, `EV=evidencia`
- `⋈_{cond}`: combinación interna con condición; `⟕_{cond}`: combinación externa izquierda.
- `γ_{grupo; COUNT(campo)→alias}`: agrupación por atributos y cálculo de conteo.
- En SQL, `COUNT(id)` no cuenta nulos; por eso, al combinar catálogos o incidentes con tablas opcionales usamos `COUNT` sobre la PK del lado derecho, no `COUNT(*)`.

## Q1. Incidentes por categoría

```text
T1 = C ⟕_{C.id_categoria = I.id_categoria} I
T2 = γ_{C.id_categoria, C.nombre; COUNT(I.id_incidente)→total}(T1)
Q1 = τ_{total DESC}(π_{C.nombre,total}(T2))
```

Incluye categorías sin incidentes (total = 0); coincide con el `LEFT JOIN` de la consulta SQL.

## Q2. Localidades con más incidentes

```text
T1 = I ⋈_{I.id_ubicacion = U.id_ubicacion} U
T2 = γ_{U.localidad; COUNT(*)→total}(T1)
Q2 = τ_{total DESC}(T2)
```

Cada incidente pertenece a una ubicación: una localidad puede agrupar numerosos incidentes.

## Q3. Número de reportes por incidente

```text
T1 = I ⟕_{I.id_incidente = RI.id_incidente} RI
T2 = γ_{I.id_incidente, I.titulo; COUNT(RI.id_reporte)→reportes}(T1)
Q3 = τ_{reportes DESC}(T2)
```

La asociación N:M permite múltiples reportes para un incidente. Incluye incidentes sin reportes.

## Q4. Usuarios que más reportan

```text
T1 = US ⟕_{US.id_usuario = R.id_usuario} R
T2 = γ_{US.id_usuario, US.nombre; COUNT(R.id_reporte)→reportes}(T1)
Q4 = τ_{reportes DESC}(T2)
```

**Fidelidad al SQL actual:** aunque el comentario dice «ciudadanos», la consulta no filtra `perfil='CIUDADANO'`: devuelve **todos los usuarios**, incluidos moderadores/administradores, con sus reportes. Si se quisiera exclusivamente ciudadanos se debería modificar tanto SQL como esta expresión.

## Q5. Incidentes pendientes y ubicación

```text
T1 = I ⋈_{I.id_estado = E.id_estado} E
T2 = T1 ⋈_{I.id_ubicacion = U.id_ubicacion} U
Q5 = π_{I.id_incidente,I.titulo,U.localidad,U.barrio}
     (σ_{E.nombre='PENDIENTE'}(T2))
```

## Q6. Seguimientos verificados y responsable

```text
T1 = S ⋈_{S.id_incidente = I.id_incidente} I
T2 = T1 ⋈_{S.id_usuario = US.id_usuario} US
Q6 = π_{S.id_seguimiento,I.titulo,US.nombre,S.fecha_seguimiento}
     (σ_{S.verificado=TRUE}(T2))
```

## Q7. Reportes asociados a más de un incidente

```text
T1 = R ⋈_{R.id_reporte = RI.id_reporte} RI
T2 = γ_{R.id_reporte; COUNT(*)→incidentes}(T1)
Q7 = σ_{incidentes>1}(T2)
```

La cláusula SQL `HAVING COUNT(*) > 1` corresponde a una selección **después** de la agrupación. La PK compuesta impide contar dos veces la misma asociación.

## Q8. Incidentes sin evidencia asociada

```text
T1 = RI ⋈_{RI.id_reporte = EV.id_reporte} EV
T2 = π_{RI.id_incidente}(T1)
Q8 = π_{I.id_incidente,I.titulo}
     (I ▷_{I.id_incidente = T2.id_incidente} T2)
```

El `NOT EXISTS` SQL se representa mediante **anti-semijoin** (o como diferencia entre los incidentes y aquellos con evidencia). Esta expresión, igual que el SQL actual, excluye incidentes cuando existe *cualquier* evidencia asociada, **sin filtrar `tipo_mime`**. Por tanto, el comentario SQL «sin evidencia fotográfica» es más específico que lo realmente ejecutado; si se desea estrictamente fotografía, hay que añadir filtro de `tipo_mime` en ambas versiones.

## Revisión y trazabilidad

| Pregunta | SQL correspondiente | Operaciones centrales |
|---|---|---|
| Q1 Categoría | Q1 | ⟕, γ, τ |
| Q2 Localidades | Q2 | ⋈, γ, τ |
| Q3 Reportes/incidente | Q3 | ⟕, γ, τ |
| Q4 Reportes/usuario | Q4 | ⟕, γ, τ |
| Q5 Pendientes | Q5 | ⋈, σ, π |
| Q6 Verificados | Q6 | ⋈, σ, π |
| Q7 Múltiples asociaciones | Q7 | ⋈, γ, σ |
| Q8 Sin evidencia | Q8 | ⋈, π, anti-semijoin |

**Pendiente de validación de aula:** contrastar el dialecto de álgebra relacional aceptado por el profesor/ReLAX. El SQL equivalente ya está en GitHub y se ejecutó en CI MySQL 8. No se han ejecutado estas expresiones en un motor de álgebra relacional.
