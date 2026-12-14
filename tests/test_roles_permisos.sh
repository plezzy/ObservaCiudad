#!/usr/bin/env bash
# Prueba de permisos de los roles MySQL (base DESECHABLE, tras 00..07).
# Desbloquea temporalmente las tres cuentas con claves de prueba, verifica
# accesos permitidos y denegados, y vuelve a bloquearlas al terminar.
# Requiere MYSQL_PWD del usuario administrador (root) en el entorno.
set -uo pipefail
ROOT=(mysql -uroot -h "${MYSQL_HOST:-127.0.0.1}" -N)
fallos=0

for c in ciudadano moderador administrador; do
  "${ROOT[@]}" -e "ALTER USER 'obs_$c'@'localhost' IDENTIFIED BY 'Prueba#Rol2026' ACCOUNT UNLOCK;"
done
trap 'for c in ciudadano moderador administrador; do "${ROOT[@]}" -e "ALTER USER '"'"'obs_$c'"'"'@'"'"'localhost'"'"' ACCOUNT LOCK;"; done' EXIT

# esperar <permitido|denegado> <cuenta> <sql>
esperar() {
  local salida
  salida=$(MYSQL_PWD='Prueba#Rol2026' mysql -u "obs_$2" -h localhost observaciudad -N -e "$3" 2>&1)
  local ok=$?
  if { [ "$1" = permitido ] && [ $ok -eq 0 ]; } || { [ "$1" = denegado ] && [ $ok -ne 0 ] && grep -q "denied" <<<"$salida"; }; then
    echo "OK   [$2] $1: $3"
  else
    echo "FALLO [$2] se esperaba $1: $3 -> $salida"; fallos=$((fallos+1))
  fi
}

esperar permitido ciudadano "SELECT COUNT(*) FROM vw_resumen_por_categoria"
esperar permitido ciudadano "SELECT fn_total_reportes_incidente(1)"
esperar permitido ciudadano "CALL sp_registrar_reporte(1,1,'Prueba de rol',1,@r)"
esperar denegado  ciudadano "SELECT * FROM usuario"
esperar denegado  ciudadano "UPDATE incidente SET id_estado=4 WHERE id_incidente=1"
esperar denegado  ciudadano "CALL sp_cambiar_estado_incidente(1,2,9,'x')"
esperar denegado  ciudadano "CALL sp_crear_incidente('x','x',1,1,9,NULL,@i)"

esperar permitido moderador "SELECT COUNT(*) FROM historial_estado"
esperar permitido moderador "CALL sp_cambiar_estado_incidente(1,2,9,'Verificado desde rol moderador')"
esperar denegado  moderador "UPDATE incidente SET id_estado=1 WHERE id_incidente=1"
esperar denegado  moderador "INSERT INTO categoria(nombre) VALUES('No permitido')"

esperar permitido administrador "SELECT COUNT(*) FROM usuario"
esperar permitido administrador "UPDATE categoria SET descripcion='Huecos y deterioro de calzadas' WHERE id_categoria=1"
esperar denegado  administrador "UPDATE incidente SET id_estado=1 WHERE id_incidente=1"
esperar denegado  administrador "DELETE FROM historial_estado"

[ $fallos -eq 0 ] && echo "OK: matriz de roles verificada" || { echo "$fallos verificaciones fallaron"; exit 1; }
