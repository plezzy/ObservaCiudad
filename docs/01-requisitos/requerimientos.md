# Requisitos y alcance — ObservaCiudad
## Problema
La información sobre deterioro de espacios públicos puede quedar fragmentada, impedir análisis territoriales y duplicar un mismo incidente por múltiples reportes.

## Objetivo
Registrar observaciones ciudadanas, agruparlas en incidentes urbanos y consultar su evolución. No es un canal oficial de atención.

## Actores funcionales
- Ciudadano: crea reportes y adjunta evidencias.
- Moderador: clasifica, asocia reportes a incidentes y realiza seguimiento.
- Administrador: gestiona catálogos y acceso.

## Requisitos funcionales
- RF01 administrar usuarios; RF02 registrar reportes; RF03 asociar evidencias.
- RF04 crear incidentes categorizados y georreferenciados; RF05 asociar reportes e incidentes N:M.
- RF06 consultar por categoría, zona y estado; RF07 registrar seguimientos; RF08 conservar historial de estado.
- RF09 generar indicadores de frecuencia y recurrencia; RF10 exponer operaciones por HTTP usando ORM.

## Reglas
1. Todo reporte pertenece a un usuario y se ubica en un lugar registrado.
2. Un reporte puede describir varios incidentes y un incidente recibir varios reportes.
3. Cada par reporte-incidente es único.
4. Cada incidente pertenece a una categoría, ubicación y estado.
5. Los cambios de estado deben ser auditables, con usuario responsable y motivo.
6. Un incidente resuelto debe contar con verificación registrada; esta regla requiere procedimientos/triggers posteriores.
7. Las evidencias se almacenan como referencias a archivo, no como binarios dentro de la BD.
8. Los datos personales no deben exponerse en consultas públicas.
9. La ubicación de reporte e incidente puede diferir en nivel de precisión; toda asociación necesita moderación.
10. Se usan datos simulados; no hay integración con autoridades.

## Fuera del MVP
Frontend, integración con servicios oficiales, clasificación automática por IA, geocodificación y almacenamiento/validación de fotografías reales.
