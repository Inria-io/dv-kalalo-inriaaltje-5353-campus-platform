#!/usr/bin/env bash
set -euo pipefail

for key in POSTGRES_PASSWORD ADMIN_PASSWORD DB_PASSWORD READONLY_PASSWORD; do
  password=${!key}
  if [[ ${#password} -lt 12 || $password != *[[:punct:]]* ]]; then
    printf 'Password policy failed for %s\n' "$key" >&2
    exit 1
  fi
done

psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" --set ON_ERROR_STOP=1 <<'SQL'
\getenv admin_pw ADMIN_PASSWORD
\getenv rw_pw DB_PASSWORD
\getenv ro_pw READONLY_PASSWORD
BEGIN;
SET password_encryption = 'scram-sha-256';
CREATE ROLE admin LOGIN PASSWORD :'admin_pw';
CREATE ROLE app_rw LOGIN PASSWORD :'rw_pw' CONNECTION LIMIT 50;
CREATE ROLE app_ro LOGIN PASSWORD :'ro_pw' CONNECTION LIMIT 10;

REVOKE ALL ON DATABASE campus FROM PUBLIC;
GRANT CONNECT ON DATABASE campus TO admin, app_rw, app_ro;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE, CREATE ON SCHEMA public TO admin;
GRANT USAGE ON SCHEMA public TO app_rw, app_ro;

SET ROLE admin;
CREATE TABLE public.items (
    id SERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL,
    attachment_key VARCHAR(300),
    attachment_name VARCHAR(200),
    attachment_type VARCHAR(100)
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.items TO app_rw;
GRANT USAGE, SELECT ON SEQUENCE public.items_id_seq TO app_rw;
GRANT SELECT ON public.items TO app_ro;
RESET ROLE;
COMMIT;
SQL
