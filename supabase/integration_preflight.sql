-- Read-only metadata inspection; does not retrieve customer records or secrets.
-- Review/run separately before approving the integration migration.
select table_name,column_name,data_type,is_nullable,column_default
from information_schema.columns where table_schema='public'
and table_name in ('sellers','expenses','delivery_records','customers','products','orders','order_items','payments')
order by table_name,ordinal_position;

select tablename,policyname,roles,cmd,qual,with_check
from pg_policies where schemaname='public' order by tablename,policyname;

select c.relname as table_name,t.tgname as trigger_name,pg_get_triggerdef(t.oid) as definition
from pg_trigger t join pg_class c on c.oid=t.tgrelid
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and not t.tgisinternal order by c.relname,t.tgname;

select n.nspname,p.proname,pg_get_function_identity_arguments(p.oid) as arguments,
p.prosecdef as security_definer,p.proacl,p.proconfig
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' order by p.proname;

select table_name,grantee,privilege_type
from information_schema.role_table_grants where table_schema='public'
and grantee in ('anon','authenticated') order by table_name,grantee,privilege_type;
