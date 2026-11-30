-- REVIEW ONLY. HerTrust-AI-Test only; separate persistent connection required.
begin isolation level read committed;
set local statement_timeout='60s';
select pg_backend_pid() as connection_pid;
select set_config('request.jwt.claim.sub','aa000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"aa000000-0000-4000-8000-000000000001","role":"authenticated"}',true);
set local role authenticated;
create temporary table ht_concurrent_response on commit drop as select public.ht_create_order(
 'dd000000-0000-4000-8000-000000000003',
 'bb000000-0000-4000-8000-000000000001',
 '[{"product_id":"cc000000-0000-4000-8000-000000000001","quantity":2,"unit_price":1000}]',
 'courier','Synthetic concurrency address',200,0,500,null,true,'easypaisa','dummy-concurrent') as body;
do $$ declare r jsonb; begin
 select body into strict r from ht_concurrent_response;
 if r is null or (r->>'id')::uuid is distinct from 'dd000000-0000-4000-8000-000000000003'::uuid
   or (r->>'total')::int is distinct from 2200 or (r->>'paid_amount')::int is distinct from 500
   or jsonb_array_length(r->'order_items') is distinct from 1
   or (r->'order_items'->0->>'quantity')::int is distinct from 2
   or (r->'order_items'->0->>'unit_price')::int is distinct from 1000
   or (r->'order_items'->0->>'unit_cost')::int is distinct from 400 then
   raise exception 'FAILED: incomplete immediate concurrent response';
 end if;
end $$;
select body as immediate_response from ht_concurrent_response;
-- STOP HERE: keep this transaction open. Run 05b on connection B.
-- Once B is visibly waiting, execute COMMIT on this connection A.
-- For rollback branch use ROLLBACK instead, as described in README.

