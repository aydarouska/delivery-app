#!/usr/bin/env bash
# Runs the database tests against a throwaway Postgres database.
# Usage: PGHOST=localhost PGUSER=postgres PGPASSWORD=postgres ./supabase/tests/run_db_tests.sh
set -euo pipefail
cd "$(dirname "$0")/.."
DB=delivery_test
psql -v ON_ERROR_STOP=1 -q -d postgres -c "drop database if exists $DB" -c "create database $DB"
# Supabase roles are cluster-wide; ignore "already exists".
psql -q -d $DB -f tests/supabase_stub.sql 2>&1 | grep -v "already exists" || true
for f in migrations/*.sql tests/test_data.sql seed.sql; do
  # pg_net is a Supabase extension; the stub provides net.http_post instead.
  sed '/create extension if not exists pg_net/d' "$f" | psql -v ON_ERROR_STOP=1 -q -d $DB
done
psql -v ON_ERROR_STOP=1 -q -d $DB -o /dev/null -f tests/db_flow_test.sql 2>&1 | sed "s/^psql:[^ ]* NOTICE:  /  /"
echo "ALL DATABASE TESTS PASSED"
