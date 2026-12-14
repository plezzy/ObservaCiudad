# Cierre de entrega — ObservaCiudad

**Equipo:** Juan Pablo Sánchez Ibáñez y William Daniel Bonilla Arias · **Entrega:** lunes 14 de diciembre de 2026

## Qué se entrega
1. **Documento:** `docs/informe-final/Informe_ObservaCiudad.pdf` (también `.docx` editable y `.md`).
2. **Scripts de base de datos:** `database/00_reset.sql` a `07_roles_permisos.sql` e `instalar.sh`.
3. **Backend con README:** `backend/`, `README.md` y `docs/GUIA_LOCAL.md`.

El cumplimiento punto por punto está en `docs/05-arquitectura/auditoria-rubrica.md`.

## Antes de la sustentación
- [ ] `git pull` y `bash database/instalar.sh --pruebas` en el equipo de la demo: debe terminar con `OK: funciones, 2 triggers, 4 procedimientos...`.
- [ ] Arrancar el backend (`python -m uvicorn backend.app.main:app --reload`) y abrir `http://127.0.0.1:8000/docs`.
- [ ] Recorrido sugerido: `POST /reportes` (ciudadano) → `POST /incidentes` (moderador) → `POST /incidentes/{id}/seguimientos` → `POST /incidentes/{id}/estado` → `GET /incidentes/{id}/historial`.
- [ ] Mostrar una denegación de rol: `MYSQL_PWD=<clave_root> bash tests/test_roles_permisos.sh`.
- [ ] Si algo falla durante la demo, `bash database/instalar.sh` deja la base como al inicio en segundos.
- [ ] Si se regenera el informe tras cambiar SQL, volver a exportar el PDF.
- [ ] No adjuntar `.env`, contraseñas ni URL de conexión privada.
