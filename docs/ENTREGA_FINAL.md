# Cierre de entrega — ObservaCiudad

**Equipo:** Juan Pablo Sánchez Ibáñez y William Daniel Bonilla Arias  
**Fecha indicada en el informe:** lunes 14 de diciembre de 2026. La fecha del sílabo no está actualizada, según el equipo.

## Componentes versionados

| Exigencia | Entregable |
|---|---|
| 8+ tablas, N:M y claves | `database/01_schema.sql` (10 tablas y tabla puente) |
| Semillas, >=10 por tabla principal | `database/02_datos.sql`; principales usuario, ubicación, incidente, reporte, evidencia, seguimiento, reporte_incidente |
| 3 vistas y 8 consultas | `database/03_vistas_consultas.sql` |
| 3 índices | `database/01_schema.sql` |
| 3 procedimientos (2 con rollback) | `database/06_procedimientos.sql` |
| 2 funciones | `database/04_funciones.sql` |
| 2 triggers | `database/05_triggers.sql` |
| 3 roles y usuarios SQL | `database/07_roles_permisos.sql` |
| Backend ORM, 10+ rutas | `backend/app/`, 19 rutas |
| Modelo Workbench | `docs/04-fisico/diagramERR.mwb` |
| Imagen EER | `docs/04-fisico/diagrama ERR.png` |
| Consultas álgebra relacional | `docs/03-logico/algebra-relacional.md` |
| 3 vistas arquitectónicas | `docs/05-arquitectura/vistas-arquitectonicas.md` |
| Documento final | `docs/informe-final/Informe_ObservaCiudad.md` |
| Guía Ubuntu, Workbench, API | `docs/GUIA_LOCAL.md` y `docs/06-api/pruebas-swagger.md` |
| Pruebas y automatización | `tests/` y `.github/workflows/sql-validation.yml` |

## Comprobaciones de cierre

- [x] Modelo Workbench y PNG subidos a `master`.
- [x] Imagen inspeccionada: se observan 10 tablas y 3 vistas.
- [x] Archivo `.mwb` inspeccionado internamente: esquema `observaciudad`, diez tablas con nombres equivalentes al DDL y tres vistas. El esquema vacío adicional `mydb` no afecta la implementación.
- [x] Informe con integrantes y fecha informados por el equipo.
- [x] Scripts SQL y backend previamente validados con MySQL 8 en GitHub Actions (7 pruebas HTTP).
- [x] Prueba automática de estructura Workbench/DDL agregada al workflow.
- [ ] **Confirmar el resultado del último workflow** de GitHub Actions que incluya `test_workbench_model.py`. Si falla, revisar XML del modelo y ajustar sólo tras analizar el motivo.
- [ ] Comprobar visualización de los tres diagramas Mermaid del documento arquitectónico.
- [ ] Verificar con el docente el dialecto de álgebra relacional extendida usado (`γ`, `τ`, outer join y anti-semijoin).
- [ ] Exportar el informe a PDF si se pide un documento único. Anexar el EER PNG y capturas de ejecución cuando corresponda.
- [ ] Confirmar que el docente acepta equipo de dos integrantes y la fecha comunicada.
- [ ] No adjuntar archivo `.env`, contraseñas ni URL de conexión privada.

## Prueba local rápida sin borrar datos

Desde la raíz del repositorio:

```bash
git pull origin master
python3 -m unittest discover -s tests -p 'test_workbench_model.py' -v
sudo mysql observaciudad -e "SELECT COUNT(*) AS incidentes FROM incidente;"
```

Para revisar el backend:

```bash
source .venv/bin/activate  # o el nombre de tu entorno virtual
python -m uvicorn backend.app.main:app --reload
```

Abrir `http://127.0.0.1:8000/docs` y consultar los endpoints documentados. La prueba del modelo Workbench no necesita servidor MySQL; la consulta sí.

**Nota:** las pruebas `tests/test_logica_negocio.sql` y `tests/test_api.py` modifican registros de prueba. No ejecutarlas de nuevo en una base que el equipo quiera conservar.

## Limitaciones declaradas

- El prototipo usa autenticación HTTP Basic configurada mediante variables del entorno local: no apto para despliegue público.
- Los roles MySQL académicos y los perfiles HTTP no son la misma capa de seguridad.
- El dataset es simulado. Los cuatro estados y cinco categorías son catálogos, no tablas transaccionales principales con mínimo de diez eventos independientes.
- No se afirma validación directa de las expresiones de álgebra relacional en ReLAX.
