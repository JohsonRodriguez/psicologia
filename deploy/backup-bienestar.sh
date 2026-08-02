#!/usr/bin/env bash
set -euo pipefail
umask 077
backup_root="${BIENESTAR_BACKUP_ROOT:-/home/johnson/backups/bienestar}"
storage_root="${BIENESTAR_STORAGE_ROOT:-/home/johnson/servicios/supabase-project/volumes/storage}"
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
target="${backup_root}/${stamp}"
mkdir -p "${target}"
docker exec supabase-db pg_dump -U postgres -d postgres -Fc --exclude-schema=realtime --exclude-schema=vault --exclude-schema=pgsodium > "${target}/postgres.dump"
tar -C "${storage_root}" -czf "${target}/storage.tar.gz" .
sha256sum "${target}/postgres.dump" "${target}/storage.tar.gz" > "${target}/SHA256SUMS"
printf '%s\n' "created_at=${stamp}" "database=postgres" "storage_source=${storage_root}" > "${target}/MANIFEST"
printf '%s\n' "${target}"
