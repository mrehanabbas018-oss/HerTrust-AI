-- PREPARED ONLY. Do NOT execute until separately approved on isolated LOCAL target.
-- Restore with --no-owner maps source ownership to local restore role deliberately.
-- Source service_role BYPASSRLS semantics are NOT reproduced by these safe fixtures.
begin;
do $$ declare n text; begin
 if current_database()<>'hertrust_restore_lab' or current_user<>'hertrust_recovery'
   or inet_server_addr() is distinct from '127.0.0.1'::inet or inet_server_port()<>55432 then
   raise exception 'Expected hertrust_restore_lab / hertrust_recovery on 127.0.0.1:55432';
 end if;
 foreach n in array array['anon','authenticated','service_role'] loop
   if exists(select 1 from pg_roles where rolname=n) then
     raise exception 'Compatibility role already exists; inspect instead of altering';
   end if;
   execute format('create role %I nologin nosuperuser nocreatedb nocreaterole noreplication nobypassrls',n);
 end loop;
end $$;
commit;
-- auth schema and uid()/jwt()/email()/role() come from the archived allowlist.
-- No invented Auth table/uid stub is required for this selected scope.
