#!/usr/bin/env bash
# Reinstala la base de demostración completa en un solo paso (Ubuntu / Git Bash).
# Uso:  bash database/instalar.sh            (pide la clave de root)
#       bash database/instalar.sh --pruebas  (además ejecuta la suite SQL)
# ¡Borra la base observaciudad existente! Solo en servidores locales.
set -euo pipefail
cd "$(dirname "$0")/.."
MYSQL=(mysql -u "${MYSQL_USER:-root}" -h "${MYSQL_HOST:-127.0.0.1}")
[ -z "${MYSQL_PWD:-}" ] && { read -rsp "Clave de ${MYSQL_USER:-root}: " MYSQL_PWD; echo; export MYSQL_PWD; }

for f in database/0*.sql; do
  echo "-> $f"
  "${MYSQL[@]}" < "$f" > /dev/null
done
if [ "${1:-}" = "--pruebas" ]; then
  echo "-> tests/test_logica_negocio.sql"
  "${MYSQL[@]}" < tests/test_logica_negocio.sql
fi
echo "Base observaciudad lista."
