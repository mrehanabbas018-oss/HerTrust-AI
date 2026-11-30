-- REVIEW ONLY. HerTrust-AI-Test only. Run after BOTH connections finish.
begin;
set local role authenticated;
select set_config('request.jwt.claim.sub','aa000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"aa000000-0000-4000-8000-000000000001","role":"authenticated"}',true);
do $$ begin
 if (select count(*) from public.orders where id='dd000000-0000-4000-8000-000000000003')<>1
   or (select count(*) from public.orders where id='dd000000-0000-4000-8000-000000000003' and total=2200 and paid_amount=500 and payment_status='partial')<>1
   or (select count(*) from public.order_items where order_id='dd000000-0000-4000-8000-000000000003')<>1
   or (select count(*) from public.order_items where order_id='dd000000-0000-4000-8000-000000000003' and quantity=2 and unit_price=1000 and unit_cost=400)<>1
   or (select count(*) from public.payments where order_id='dd000000-0000-4000-8000-000000000003')<>1
   or (select count(*) from public.payments where order_id='dd000000-0000-4000-8000-000000000003' and kind='advance' and amount=500 and method='easypaisa')<>1 then
   raise exception 'FAILED: concurrent create counts/totals';
 end if;
end $$;
select 'PASS: one order, one item and one advance after concurrent retry' as result;
rollback;
