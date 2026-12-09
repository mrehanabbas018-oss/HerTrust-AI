-- ONE READ-ONLY result; owner runs in Dev SQL Editor after verifying liqlqasqyatjxayqfwpr.
-- No application row contents, credentials or function bodies returned.
with metadata as (
-- ONE READ-ONLY statement. Owner may run separately and provide its metadata output.
-- No application rows, credentials, connection settings or function bodies read.
-- This file is NOT automatically executed on any project.
with target as (
 select c.oid,c.relname,c.relrowsecurity,c.relforcerowsecurity,c.relowner,c.relacl
 from pg_class c join pg_namespace n on n.oid=c.relnamespace
 where n.nspname='public' and c.relname in ('sellers','expenses','delivery_records')
 and c.relkind in ('r','p')
)
select jsonb_build_object(
 'tables',coalesce((select jsonb_agg(jsonb_build_object(
   'table',t.relname,'owner',pg_get_userbyid(t.relowner),'rls',t.relrowsecurity,
   'force_rls',t.relforcerowsecurity,
   'columns',(select jsonb_agg(jsonb_build_object('name',a.attname,
     'type',format_type(a.atttypid,a.atttypmod),'not_null',a.attnotnull,
     'identity',a.attidentity,'generated',a.attgenerated,
     'default',pg_get_expr(d.adbin,d.adrelid)) order by a.attnum)
     from pg_attribute a left join pg_attrdef d on d.adrelid=a.attrelid and d.adnum=a.attnum
     where a.attrelid=t.oid and a.attnum>0 and not a.attisdropped),
   'constraints',(select coalesce(jsonb_agg(jsonb_build_object('name',conname,'definition',pg_get_constraintdef(oid,true)) order by conname),'[]'::jsonb) from pg_constraint where conrelid=t.oid),
   'indexes',(select coalesce(jsonb_agg(indexdef order by indexname),'[]'::jsonb) from pg_indexes where schemaname='public' and tablename=t.relname),
   'policies',(select coalesce(jsonb_agg(to_jsonb(p) order by p.policyname),'[]'::jsonb) from pg_policies p where p.schemaname='public' and p.tablename=t.relname),
   'table_acl',t.relacl,
   'column_grants',(select coalesce(jsonb_agg(to_jsonb(g) order by g.column_name,g.grantee,g.privilege_type),'[]'::jsonb) from information_schema.column_privileges g where g.table_schema='public' and g.table_name=t.relname),
   'triggers',(select coalesce(jsonb_agg(jsonb_build_object('name',tgname,'definition',pg_get_triggerdef(oid,true)) order by tgname),'[]'::jsonb) from pg_trigger where tgrelid=t.oid and not tgisinternal)
 ) order by t.relname) from target t),'[]'::jsonb),
 'business_tables',(select coalesce(jsonb_agg(c.relname order by c.relname),'[]'::jsonb)
   from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public'
   and c.relname in ('customers','products','orders','order_items','payments') and c.relkind in ('r','p'))
) as schema_metadata
)
select schema_metadata || jsonb_build_object(
 'inspection_role',current_user,'server_version',current_setting('server_version'),
 'can_create_public',has_schema_privilege(current_user,'public','CREATE'),
 'row_counts',jsonb_build_object('sellers',(select count(*) from public.sellers),
   'expenses',(select count(*) from public.expenses),'delivery_records',(select count(*) from public.delivery_records)),
 'business_type_conflicts',(select coalesce(jsonb_agg(t.typname),'[]'::jsonb) from pg_type t join pg_namespace n on n.oid=t.typnamespace where n.nspname='public' and t.typname in ('customers','products','orders','order_items','payments')),
 'rpc_conflicts',(select coalesce(jsonb_agg(jsonb_build_object('name',p.proname,'arguments',pg_get_function_identity_arguments(p.oid))),'[]'::jsonb) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('ht_order_json','ht_create_order','ht_record_payment','ht_set_order_status','ht_set_due_dates')),
 'ht_relation_conflicts',(select coalesce(jsonb_agg(c.relname),'[]'::jsonb) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and left(c.relname,3)='ht_'),
 'delivery_constraint_conflicts',(select coalesce(jsonb_agg(conname),'[]'::jsonb) from pg_constraint where conrelid='public.delivery_records'::regclass and conname='ht_delivery_same_seller_order'),
 'event_triggers',(select coalesce(jsonb_agg(jsonb_build_object('name',evtname,'event',evtevent,'enabled',evtenabled,'tags',evttags)),'[]'::jsonb) from pg_event_trigger)
) as preflight_report from metadata;