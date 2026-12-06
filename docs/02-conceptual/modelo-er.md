# Modelo conceptual (propuesta)
Se modelan entidades, atributos y cardinalidades. Es distinto del diagrama físico EER de MySQL Workbench.

```mermaid
erDiagram
  USUARIO ||--o{ REPORTE : presenta
  USUARIO ||--o{ SEGUIMIENTO : redacta
  USUARIO ||--o{ HISTORIAL_ESTADO : registra
  UBICACION ||--o{ REPORTE : localiza
  UBICACION ||--o{ INCIDENTE : localiza
  CATEGORIA ||--o{ INCIDENTE : clasifica
  ESTADO ||--o{ INCIDENTE : vigente
  ESTADO ||--o{ HISTORIAL_ESTADO : nuevo
  REPORTE ||--o{ EVIDENCIA : adjunta
  REPORTE ||--o{ REPORTE_INCIDENTE : refiere
  INCIDENTE ||--o{ REPORTE_INCIDENTE : agrupa
  INCIDENTE ||--o{ SEGUIMIENTO : recibe
  INCIDENTE ||--o{ HISTORIAL_ESTADO : historiza
  USUARIO { int id_usuario PK }
  REPORTE { int id_reporte PK }
  INCIDENTE { int id_incidente PK }
  REPORTE_INCIDENTE { int id_reporte PK,FK int id_incidente PK,FK }
  EVIDENCIA { int id_evidencia PK }
  CATEGORIA { int id_categoria PK }
  UBICACION { int id_ubicacion PK }
  ESTADO { int id_estado PK }
  HISTORIAL_ESTADO { int id_historial PK }
  SEGUIMIENTO { int id_seguimiento PK }
```

## Decisiones
- La tabla de asociación materializa N:M. Su PK compuesta impide asociaciones duplicadas.
- Estado actual e historial se mantienen separados: se necesita lógica transaccional para evitar divergencia.
- Reporte e incidente representan hechos diferentes: una observación y un problema urbano persistente.

## Validación pendiente
Evaluar casos de incidentes simultáneos, evidencia ausente, cambios de estado inválidos y modificación de ubicación. Confirmar diagrama visual en herramienta acordada.
