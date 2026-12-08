#!/usr/bin/env bash
# Backs up the local development database named in backend/.env.
#
#   bash scripts/backup-local-db.sh            # dump now
#   bash scripts/backup-local-db.sh --restore <file>   # restore a dump into the same database
#
# Dumps go to ~/Backups/niikat-local (outside iCloud-synced folders), named
# <database>-<timestamp>.dump, and each one is read back with pg_restore to
# prove it's usable. The newest 30 are kept. Refuses to touch anything that
# isn't on localhost, so it can never be pointed at production by mistake.
set -euo pipefail

cd "$(dirname "$0")/.."
BACKUP_DIR="${NIKAT_BACKUP_DIR:-$HOME/Backups/niikat-local}"
KEEP=30

url=$(grep '^DATABASE_URL=' .env | head -1 | cut -d= -f2- | tr -d '"' | cut -d'?' -f1)
host=$(printf '%s' "$url" | sed -E 's#^[a-z]+://([^@]*@)?([^:/]+).*#\2#')
db=$(printf '%s' "$url" | sed -E 's#.*/##')
if [[ "$host" != "localhost" && "$host" != "127.0.0.1" ]]; then
  echo "Refusing: DATABASE_URL points at '$host', not localhost." >&2
  exit 1
fi
mkdir -p "$BACKUP_DIR"

if [[ "${1:-}" == "--restore" ]]; then
  file="${2:?usage: --restore <dump file>}"
  echo "Restoring $file into $db on $host (existing objects are replaced)."
  read -r -p "Type the database name ($db) to continue: " answer
  [[ "$answer" == "$db" ]] || { echo "Cancelled."; exit 1; }
  # Safety copy of the current state first, so a restore can be undone.
  "$0"
  pg_restore --clean --if-exists --no-owner --dbname "$url" "$file"
  echo "Restored."
  exit 0
fi

file="$BACKUP_DIR/$db-$(date +%Y%m%d-%H%M%S).dump"
pg_dump --format=custom --no-owner --file "$file" "$url"
entries=$(pg_restore --list "$file" | grep -vc '^;')
rows=$(psql "$url" -tAc 'select coalesce(sum(n_live_tup),0) from pg_stat_user_tables')
echo "Backed up $db ($entries objects, ~$rows rows) to $file ($(du -h "$file" | cut -f1))"

ls -1t "$BACKUP_DIR"/"$db"-*.dump | tail -n +$((KEEP + 1)) | xargs -r rm --
