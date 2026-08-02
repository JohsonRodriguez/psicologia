#!/usr/bin/env bash
set -euo pipefail
dump_file="${1:?Uso: restore-drill.sh /ruta/postgres.dump}"
test -f "${dump_file}"
drill_db="bienestar_restore_drill_$(date -u +%Y%m%d%H%M%S)"
restore_list="$(mktemp)"
filtered_list="${restore_list}.filtered"
container_list="/tmp/${drill_db}.list"
cleanup(){ docker exec supabase-db dropdb -U postgres --if-exists "${drill_db}" >/dev/null 2>&1 || true; docker exec supabase-db rm -f "${container_list}" >/dev/null 2>&1 || true; rm -f "${restore_list}" "${filtered_list}"; }
trap cleanup EXIT
docker exec supabase-db createdb -U postgres "${drill_db}"
docker exec -i supabase-db pg_restore -l < "${dump_file}" > "${restore_list}"
grep -v 'supabase_vault' "${restore_list}" > "${filtered_list}"
docker cp "${filtered_list}" "supabase-db:${container_list}" >/dev/null
docker exec -i supabase-db pg_restore -U postgres -d "${drill_db}" --no-owner --no-privileges -L "${container_list}" < "${dump_file}"
table_count="$(docker exec supabase-db psql -U postgres -d "${drill_db}" -Atc "select count(*) from information_schema.tables where table_schema='public' and table_type='BASE TABLE'")"
rls_missing="$(docker exec supabase-db psql -U postgres -d "${drill_db}" -Atc "select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind in('r','p') and not c.relrowsecurity")"
test "${table_count}" -gt 20
test "${rls_missing}" -eq 0
printf 'RESTORE_DRILL_OK database=%s public_tables=%s rls_missing=%s\n' "${drill_db}" "${table_count}" "${rls_missing}"
