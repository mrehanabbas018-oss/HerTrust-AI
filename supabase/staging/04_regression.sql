-- REVIEW ONLY. HerTrust-AI-Test only. Run whole file on one owner connection.
-- All test mutations/helper objects roll back. Stop on ANY unexpected error.
begin;
create schema ht_stage_checks;
grant usage on schema ht_stage_checks to authenticated,anon;
create function ht_stage_checks.ok(b boolean,m text) returns void
language plpgsql security invoker as $$ begin
 if b is distinct from true then raise exception 'FAILED: %',m; end if;
end $$;
create function ht_stage_checks.reject(sql_text text,states text[]) returns void
language plpgsql security invoker as $$
declare failed boolean:=false;
begin
 begin execute sql_text;
 exception when others then
   if not (sqlstate=any(states)) then raise; end if;
   failed:=true;
 end;
 if not failed then raise exception 'FAILED: forbidden operation succeeded'; end if;
end $$;
grant execute on all functions in schema ht_stage_checks to authenticated,anon;
select ht_stage_checks.ok((select provolatile='v' and not prosecdef
 and proconfig @> array['search_path=""'] from pg_proc where oid='public.ht_order_json(uuid)'::regprocedure),'helper metadata');
select ht_stage_checks.ok(not has_function_privilege('authenticated','public.ht_order_json(uuid)','execute')
 and not has_function_privilege('anon','public.ht_order_json(uuid)','execute'),'helper client execute revoked');
select set_config('request.jwt.claim.sub','aa000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"aa000000-0000-4000-8000-000000000001","role":"authenticated"}',true);
set local role authenticated;
select ht_stage_checks.ok(current_user='authenticated'
 and current_setting('row_security')='on'
 and not (select rolsuper or rolbypassrls from pg_roles where rolname=current_user)
 and not exists(select 1 from pg_class where oid in ('public.customers'::regclass,'public.products'::regclass,'public.orders'::regclass,'public.order_items'::regclass,'public.payments'::regclass)
   and relowner=(select oid from pg_roles where rolname=current_user)), 'seller A runs without owner/BYPASSRLS privileges');
do $$ declare
 items jsonb := '[{"product_id":"cc000000-0000-4000-8000-000000000001","quantity":2,"unit_price":1000},{"product_id":"cc000000-0000-4000-8000-000000000002","quantity":3,"unit_price":250}]';
 o uuid := 'dd000000-0000-4000-8000-000000000001';
 c uuid := 'bb000000-0000-4000-8000-000000000001';
 r jsonb; replay jsonb; p jsonb;
begin
 r:=public.ht_create_order(o,c,items,'courier','Synthetic test address',200,50,500,null,true,'jazzcash','dummy-advance');
 perform ht_stage_checks.ok(r is not null and (r->>'id')::uuid=o and (r->>'total')::int=2950
   and (r->>'paid_amount')::int=500 and r->>'payment_status'='partial'
   and jsonb_array_length(r->'order_items')=2 and not (r ? 'request_payload'),'immediate complete order');
 perform ht_stage_checks.ok((select count(*)=2 and sum((i->>'quantity')::int*(i->>'unit_price')::int)=2750
   and sum((i->>'quantity')::int*(i->>'unit_cost')::int)=1100
   from jsonb_array_elements(r->'order_items') i),'immediate item amounts and cost snapshots');
 replay:=public.ht_create_order(o,c,items,'courier','Synthetic test address',200,50,500,null,true,'jazzcash','dummy-advance');
 perform ht_stage_checks.ok(r=replay,'identical create retry response');
 perform ht_stage_checks.ok((select count(*)=1 and sum(amount)=500 and min(method)='jazzcash'
   and min(kind)='advance' from public.payments where order_id=o),'one confirmed advance');
 perform ht_stage_checks.ok((select count(*)=1 from public.orders where id=o)
   and (select count(*)=2 from public.order_items where order_id=o),'no duplicated order/items');
 perform ht_stage_checks.reject(format('select public.ht_create_order(%L,%L,%L::jsonb,''courier'',''Synthetic test address'',200,50,500,null,false,''jazzcash'',''dummy-advance'')',gen_random_uuid(),c,items),array['P0001']);
 perform ht_stage_checks.reject(format('select public.ht_create_order(%L,%L,%L::jsonb,''courier'',''Synthetic test address'',200,50,500,null,true,null,null)',gen_random_uuid(),c,items),array['P0001']);
 perform ht_stage_checks.reject(format('select public.ht_create_order(%L,%L,%L::jsonb,''courier'',''Synthetic test address'',200,50,500,null,true,''cash'',''dummy-advance'')',o,c,items),array['P0001']);
 -- Force a later item failure and verify no partially created order.
 perform ht_stage_checks.reject(format('select public.ht_create_order(%L,%L,%L::jsonb,''courier'',null,0,0,0,null,false,null,null)',
   'dd000000-0000-4000-8000-000000000099',c,'[{"product_id":"cc000000-0000-4000-8000-000000000001","quantity":1,"unit_price":1000},{"product_id":"cc000000-0000-4000-8000-000000000003","quantity":1,"unit_price":250}]'),array['P0001']);
 perform ht_stage_checks.ok(not exists(select 1 from public.orders where id='dd000000-0000-4000-8000-000000000099'),'failed creation leaves no order');
 p:=public.ht_record_payment('ee000000-0000-4000-8000-000000000001',o,250,'bank','dummy-partial');
 perform ht_stage_checks.ok(p=public.ht_record_payment('ee000000-0000-4000-8000-000000000001',o,250,'bank','dummy-partial'),'payment replay response');
 perform ht_stage_checks.ok((select paid_amount=750 and payment_status='partial' from public.orders where id=o)
   and (select count(*)=2 and sum(amount)=750 from public.payments where order_id=o),'partial payment counted once');
 perform ht_stage_checks.reject(format('select public.ht_record_payment(''ee000000-0000-4000-8000-000000000001'',%L,251,''bank'',''dummy-partial'')',o),array['P0001']);
 perform ht_stage_checks.reject(format('select public.ht_record_payment(%L,%L,2201,''cash'',null)',gen_random_uuid(),o),array['P0001']);
 perform public.ht_record_payment('ee000000-0000-4000-8000-000000000002',o,2200,'cash',null);
 perform ht_stage_checks.ok((select paid_amount=2950 and payment_status='paid' from public.orders where id=o)
   and (select count(*)=3 and sum(amount)=2950 from public.payments where order_id=o),'settlement equals total');
 perform ht_stage_checks.ok(p=public.ht_record_payment('ee000000-0000-4000-8000-000000000001',o,250,'bank','dummy-partial'),'old payment replay after settlement');
 insert into public.delivery_records(seller_id,customer_name,customer_phone,delivery_address,order_items,delivery_time,order_id)
   values(auth.uid(),'Dummy A','03000000001','Synthetic address','Dummy items',now(),o);
 r:=public.ht_create_order('dd000000-0000-4000-8000-000000000002',c,items,'courier',null,0,0,0,null,false,null,null);
 perform ht_stage_checks.ok((r->>'paid_amount')::int=0 and r->>'payment_status'='unpaid'
   and not exists(select 1 from public.payments where order_id='dd000000-0000-4000-8000-000000000002'),'zero advance has no ledger row');
 perform ht_stage_checks.reject(format('select public.ht_order_json(%L)',o),array['42501']);
 perform ht_stage_checks.reject(format('insert into public.payments(id,seller_id,order_id,amount,method) values(%L,%L,%L,1,''cash'')',gen_random_uuid(),auth.uid(),o),array['42501']);
end $$;
-- Switch BOTH JWT settings and role: queries must now run as seller B, not owner.
reset role;
select set_config('request.jwt.claim.sub','aa000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"aa000000-0000-4000-8000-000000000002","role":"authenticated"}',true);
set local role authenticated;
select ht_stage_checks.ok(current_user='authenticated'
 and auth.uid()='aa000000-0000-4000-8000-000000000002'::uuid
 and not (select rolsuper or rolbypassrls from pg_roles where rolname=current_user), 'seller B role and identity');
select ht_stage_checks.ok(not exists(select 1 from public.orders)
 and not exists(select 1 from public.order_items) and not exists(select 1 from public.payments)
 and (select count(*)=1 from public.customers) and (select count(*)=1 from public.products),'seller B cannot read A data');
select ht_stage_checks.reject($q$select public.ht_record_payment(gen_random_uuid(),'dd000000-0000-4000-8000-000000000001',1,'cash',null)$q$,array['P0001']);
select ht_stage_checks.reject($q$select public.ht_set_order_status('dd000000-0000-4000-8000-000000000001','confirmed')$q$,array['P0001']);
select ht_stage_checks.reject($q$select public.ht_create_order(gen_random_uuid(),'bb000000-0000-4000-8000-000000000001','[{"product_id":"cc000000-0000-4000-8000-000000000003","quantity":1,"unit_price":250}]','courier',null,0,0,0,null,false,null,null)$q$,array['P0001']);
select ht_stage_checks.reject($q$select public.ht_create_order(gen_random_uuid(),'bb000000-0000-4000-8000-000000000002','[{"product_id":"cc000000-0000-4000-8000-000000000001","quantity":1,"unit_price":1000}]','courier',null,0,0,0,null,false,null,null)$q$,array['P0001']);
select ht_stage_checks.reject($q$select public.ht_create_order('dd000000-0000-4000-8000-000000000001','bb000000-0000-4000-8000-000000000002','[{"product_id":"cc000000-0000-4000-8000-000000000003","quantity":1,"unit_price":250}]','courier',null,0,0,0,null,false,null,null)$q$,array['P0001']);
select ht_stage_checks.reject($q$insert into public.customers(seller_id,name,phone) values('aa000000-0000-4000-8000-000000000001','Forbidden','03000000099')$q$,array['42501']);
select ht_stage_checks.reject($q$insert into public.delivery_records(seller_id,customer_name,customer_phone,delivery_address,order_items,delivery_time,order_id) values('aa000000-0000-4000-8000-000000000002','Dummy','03000000002','Test','Test',now(),'dd000000-0000-4000-8000-000000000001')$q$,array['23503']);
select ht_stage_checks.ok(not exists(select 1 from public.delivery_records),'seller B cannot read A delivery');
-- Positive controls distinguish isolation from a blanket permission failure.
select public.ht_create_order('dd000000-0000-4000-8000-000000000004','bb000000-0000-4000-8000-000000000002',
 '[{"product_id":"cc000000-0000-4000-8000-000000000003","quantity":1,"unit_price":250}]','courier',null,0,0,0,null,false,null,null);
select public.ht_record_payment('ee000000-0000-4000-8000-000000000004','dd000000-0000-4000-8000-000000000004',100,'cash',null);
select ht_stage_checks.ok((select count(*)=1 and sum(total)=250 and sum(paid_amount)=100 from public.orders)
 and (select count(*)=1 and sum(amount)=100 from public.payments),'seller B can create/read/pay its own order');
reset role;
set local role anon;
select ht_stage_checks.ok(current_user='anon'
 and not (select rolsuper or rolbypassrls from pg_roles where rolname=current_user), 'anon role cannot bypass RLS');
select ht_stage_checks.reject($q$select public.ht_order_json('dd000000-0000-4000-8000-000000000001')$q$,array['42501']);
select ht_stage_checks.reject($q$select public.ht_record_payment(gen_random_uuid(),'dd000000-0000-4000-8000-000000000001',1,'cash',null)$q$,array['42501']);
reset role;
select 'PASS: regression assertions completed; temporary mutations will roll back' as result;
rollback;
