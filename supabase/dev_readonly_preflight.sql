-- Authorized READ-ONLY Dev preflight. Target liqlqasqyatjxayqfwpr only.
-- No DDL/DML or application row contents. Run whole file as postgres in Dev SQL Editor.
begin transaction isolation level repeatable read read only;
select current_user as inspection_role, version() as postgres_version,
 has_schema_privilege(current_user,'public','CREATE') as can_create_in_public;
select requested_name,to_regclass('public.'||requested_name) as existing_relation
from unnest(array['sellers','expenses','delivery_records','customers','products','orders','order_items','payments']) requested_name;
-- The 3 existing tables must exist; all 5 business relations AND their type names must be absent.
select n.nspname,t.typname,t.typtype from pg_type t join pg_namespace n on n.oid=t.typnamespace
where n.nspname='public' and t.typname in ('customers','products','orders','order_items','payments');
-- Any listed function (including overloads) or ht_ relation is a conflict requiring review.
select p.proname,pg_get_function_identity_arguments(p.oid) as arguments,
 p.prosecdef,p.provolatile,p.proacl,p.proconfig
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and p.proname in ('ht_order_json','ht_create_order','ht_record_payment','ht_set_order_status','ht_set_due_dates');
select c.relname,c.relkind from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and left(c.relname,3)='ht_';
-- Event triggers can affect DDL even if the original tables have no row triggers.
select evtname,evtevent,evtenabled,evttags from pg_event_trigger order by evtname;
select conname,conrelid::regclass as table_name,pg_get_constraintdef(oid,true) as definition
from pg_constraint where conrelid='public.delivery_records'::regclass
and conname='ht_delivery_same_seller_order';
select table_name,column_name,data_type,udt_name,is_nullable,column_default
from information_schema.columns where table_schema='public'
and table_name in ('sellers','expenses','delivery_records') order by table_name,ordinal_position;
select c.relname,pg_get_userbyid(c.relowner) as owner,c.relrowsecurity,c.relforcerowsecurity,c.relacl
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relname in ('sellers','expenses','delivery_records');
select tablename,policyname,roles,permissive,cmd,qual,with_check from pg_policies
where schemaname='public' and tablename in ('sellers','expenses','delivery_records') order by tablename,policyname;
select c.relname,t.tgname,pg_get_triggerdef(t.oid,true) as definition
from pg_trigger t join pg_class c on c.oid=t.tgrelid join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relname in ('sellers','expenses','delivery_records') and not t.tgisinternal;
-- Counts only, not seller/customer record contents. Owner role avoids RLS-filtered counts.
select 'sellers' as table_name,count(*) as row_count from public.sellers
union all select 'expenses',count(*) from public.expenses
union all select 'delivery_records',count(*) from public.delivery_records;
commit;
-- Any error: stop, issue ROLLBACK if the connection remains in a failed transaction,
-- and report the error. Do not remove existing objects to make this preflight pass.
