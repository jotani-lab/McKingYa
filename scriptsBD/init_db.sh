#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DB_NAME="${DB_NAME:-5to_McKingYa}"
DB_USER="${DB_USER:-5to_agbd}"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-3306}"
DB_PROTOCOL="${DB_PROTOCOL:-socket}"
DB_PASSWORD="${DB_PASSWORD:-}"

if ! command -v mysql >/dev/null 2>&1; then
    printf 'Error: no se encontró el cliente mysql en PATH.\n' >&2
    exit 1
fi

if [[ ! "$DB_NAME" =~ ^[A-Za-z0-9_]+$ ]]; then
    printf 'Error: DB_NAME solo puede contener letras, números y guion bajo.\n' >&2
    exit 1
fi

if [[ ! "$DB_PORT" =~ ^[0-9]+$ ]]; then
    printf 'Error: DB_PORT debe ser numérico.\n' >&2
    exit 1
fi

if [[ "$DB_PROTOCOL" != "socket" && "$DB_PROTOCOL" != "tcp" ]]; then
    printf 'Error: DB_PROTOCOL debe ser socket o tcp.\n' >&2
    exit 1
fi

if [[ -z "$DB_PASSWORD" ]]; then
    if [[ ! -r /dev/tty ]]; then
        printf 'Error: define DB_PASSWORD o ejecuta el script desde una terminal interactiva.\n' >&2
        exit 1
    fi

    read -r -s -p "Contraseña de MySQL para ${DB_USER}: " DB_PASSWORD < /dev/tty
    printf '\n' > /dev/tty
fi

if [[ "$DB_PASSWORD" == *$'\n'* || "$DB_PASSWORD" == *$'\r'* ]]; then
    printf 'Error: la contraseña no puede contener saltos de línea.\n' >&2
    exit 1
fi

escaped_password="${DB_PASSWORD//\\/\\\\}"
escaped_password="${escaped_password//\"/\\\"}"

umask 077
client_config="$(mktemp "${TMPDIR:-/tmp}/5to_McKingYa-mysql.XXXXXX")"
trap 'rm -f -- "$client_config"' EXIT

printf '[client]\nhost=%s\nport=%s\nprotocol=%s\nuser=%s\ndefault-character-set=utf8mb4\npassword="%s"\n' \
    "$DB_HOST" "$DB_PORT" "$DB_PROTOCOL" "$DB_USER" "$escaped_password" \
    > "$client_config"

printf 'Preparando la base "%s" en %s:%s como %s.\n' \
    "$DB_NAME" "$DB_HOST" "$DB_PORT" "$DB_USER"

mysql --defaults-extra-file="$client_config" \
    --execute="CREATE DATABASE IF NOT EXISTS \`$DB_NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci"

existing_tables="$(
    mysql --defaults-extra-file="$client_config" \
        --batch --skip-column-names \
        --execute="SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$DB_NAME'"
)"

if [[ "$existing_tables" != "0" ]]; then
    printf 'Error: la base "%s" ya contiene tablas; no se modificó ni se borró.\n' "$DB_NAME" >&2
    printf 'Usa una base vacía para inicializarla.\n' >&2
    exit 1
fi

for sql_file in \
    01_ddl.sql \
    02_procedimientos.sql \
    03_datos_prueba.sql \
    04_verificar.sql
do
    printf 'Aplicando %s...\n' "$sql_file"
    mysql --defaults-extra-file="$client_config" \
        --database="$DB_NAME" < "$SCRIPT_DIR/$sql_file"
done

printf 'Base "%s" inicializada y verificada correctamente.\n' "$DB_NAME"
