-- Minimal stand-in for the Supabase platform objects the migrations rely on.
-- ONLY for running tests on plain Postgres; never apply this to a real project.
-- Minimal stand-in for the Supabase platform objects the migrations rely on.
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create schema auth;
create table auth.users (id uuid primary key default gen_random_uuid(), email text, raw_user_meta_data jsonb default '{}');
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
grant usage on schema auth to anon, authenticated, service_role;
grant execute on function auth.uid() to anon, authenticated, service_role;
create publication supabase_realtime;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
grant usage on schema public to anon, authenticated, service_role;

-- pg_net / vault stand-ins (push trigger)
create schema if not exists extensions;
create schema if not exists net;
create table net.calls (url text, body jsonb);
create function net.http_post(url text, headers jsonb, body jsonb) returns bigint
  language sql as $$ insert into net.calls values (url, body) returning 1::bigint $$;
create schema if not exists vault;
create table vault.decrypted_secrets (name text, decrypted_secret text);
grant usage on schema net, vault to anon, authenticated, service_role;
