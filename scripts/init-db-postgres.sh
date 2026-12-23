#!/bin/bash
# Creates the schema and loads the catalog. The postgres image runs this script once, when the data
# volume is empty. Everything is one transaction: any error stops the container with that error.
# The admin account is created by the app on first start (ADMIN_EMAIL / ADMIN_PASSWORD).
set -euo pipefail

SEED=/seed-data

psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 --quiet --single-transaction \
  -f /schema.sql \
  -f "$SEED/security_domains.sql" \
  -f "$SEED/security_controls.sql" \
  -f "$SEED/action_items.sql" \
  -f "$SEED/scoring_default.sql" \
  -f - <<'SQL'
-- The catalog comes with explicit ids: move the sequences past them
SELECT setval(pg_get_serial_sequence('security_domains', 'id'), MAX(id)) FROM security_domains;
SELECT setval(pg_get_serial_sequence('security_controls', 'id'), MAX(id)) FROM security_controls;
SELECT setval(pg_get_serial_sequence('action_items', 'id'), MAX(id)) FROM action_items;
SQL

echo "Database initialized: $(psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -At -c 'SELECT count(*) FROM action_items') measures"
