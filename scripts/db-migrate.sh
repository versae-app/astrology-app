#!/usr/bin/env bash
# Apply database migrations in supabase/migrations to the Supabase database.
# Already-applied migrations are skipped, so this is safe to run any time.
#
#   scripts/db-migrate.sh            show what would be applied, then ask to confirm
#   scripts/db-migrate.sh --dry-run  only show what would be applied
#
# Reads SUPABASE_DB_URL from .env (copy .env.example to start).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SUPABASE_CLI_VERSION="2.122.1"

if [[ -z "${SUPABASE_DB_URL:-}" && -f "$ROOT/.env" ]]; then
    set -a
    # shellcheck source=/dev/null
    source "$ROOT/.env"
    set +a
fi
if [[ -z "${SUPABASE_DB_URL:-}" || "$SUPABASE_DB_URL" == *"[YOUR-DATABASE-PASSWORD]"* ]]; then
    echo "Set SUPABASE_DB_URL in .env with your database password (see .env.example)." >&2
    exit 1
fi

cd "$ROOT"
supabase() { npx --yes "supabase@$SUPABASE_CLI_VERSION" "$@"; }

supabase db push --db-url "$SUPABASE_DB_URL" --dry-run
if [[ "${1:-}" != "--dry-run" ]]; then
    supabase db push --db-url "$SUPABASE_DB_URL"
fi
