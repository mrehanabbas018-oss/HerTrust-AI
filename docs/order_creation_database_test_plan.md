# Order creation snapshot and retry database test plan

Not executed. Run only after approval in an isolated Supabase test database with the corrected migration deployed. Do not run against the live project. Use synthetic fixtures and an authenticated seller session; never paste real JWTs or keys into reports.

Prepare seller A and seller B using the project's supported test-user provisioning. Seller A needs an active customer and two active products: P1 cost 400 / sell 1000, P2 cost 100 / sell 250. Record their UUIDs privately. Set their initial table state using approved fixture setup, outside the test below. Use a fresh request UUID for each test run.

## Metadata and access checks

As the database test owner, inspect pg_proc for ht_order_json(uuid): provolatile must be 'v', prosecdef false, proconfig must contain search_path="". Confirm has_function_privilege('authenticated','public.ht_order_json(uuid)','EXECUTE') and the equivalent anon check both return false. Confirm PUBLIC has no EXECUTE entry in the function ACL. Check ht_create_order remains VOLATILE (the default), SECURITY DEFINER with empty search_path and authenticated-only client EXECUTE.

## Immediate response and same-request replay

Using a trusted isolated test connection, substitute only synthetic fixture UUIDs below. Configure auth.uid() as seller A using the test harness, then SET LOCAL ROLE authenticated inside BEGIN. The assertion block calls the RPC and validates its returned JSON immediately, before any follow-up fetch or commit. Do not call the restricted helper directly.

```sql
begin;
-- Isolated test harness only: replace UUID with synthetic seller A.
select set_config('request.jwt.claim.sub', '<SELLER_A_UUID>', true);
select set_config('request.jwt.claims', '{"sub":"<SELLER_A_UUID>","role":"authenticated"}', true);
set local role authenticated;
do $$
declare
 request_id uuid := gen_random_uuid();
 customer_id uuid := '<CUSTOMER_A_UUID>';
 p1 uuid := '<PRODUCT_A1_UUID>';
 p2 uuid := '<PRODUCT_A2_UUID>';
 items jsonb;
 first_response jsonb;
 retry_response jsonb;
begin
 items := jsonb_build_array(
   jsonb_build_object('product_id',p1,'quantity',2,'unit_price',1000),
   jsonb_build_object('product_id',p2,'quantity',3,'unit_price',250));
 first_response := public.ht_create_order(
   request_id,customer_id,items,'courier','Synthetic test delivery address',
   200,50,500,'Snapshot test',true,'jazzcash','synthetic-advance');
 if first_response is null
   or (first_response->>'id')::uuid is distinct from request_id
   or (first_response->>'total')::integer is distinct from 2950
   or (first_response->>'advance_amount')::integer is distinct from 500
   or (first_response->>'paid_amount')::integer is distinct from 500
   or first_response->>'payment_status' is distinct from 'partial'
   or jsonb_array_length(first_response->'order_items') is distinct from 2
   or first_response ? 'request_payload' then
   raise exception 'Immediate creation response is incomplete or incorrect';
 end if;
 if (select count(*) from jsonb_array_elements(first_response->'order_items') i
     where (i->>'product_id')::uuid=p1 and (i->>'quantity')::integer=2
       and (i->>'unit_price')::integer=1000 and (i->>'unit_cost')::integer=400) <> 1
   or (select count(*) from jsonb_array_elements(first_response->'order_items') i
     where (i->>'product_id')::uuid=p2 and (i->>'quantity')::integer=3
       and (i->>'unit_price')::integer=250 and (i->>'unit_cost')::integer=100) <> 1 then
   raise exception 'Immediate response omitted or corrupted item snapshots';
 end if;
 retry_response := public.ht_create_order(
   request_id,customer_id,items,'courier','Synthetic test delivery address',
   200,50,500,'Snapshot test',true,'jazzcash','synthetic-advance');
 if retry_response is distinct from first_response then
   raise exception 'Identical retry changed the response';
 end if;
 if (select count(*) from public.orders where id=request_id) <> 1
   or (select count(*) from public.order_items where order_id=request_id) <> 2
   or (select count(*) from public.payments where order_id=request_id) <> 1
   or (select count(*) from public.payments where order_id=request_id
       and kind='advance' and amount=500 and method='jazzcash'
       and reference='synthetic-advance') <> 1
   or (select sum(amount) from public.payments where order_id=request_id) is distinct from 500::bigint then
   raise exception 'Retry duplicated order/items/advance';
 end if;
end $$;
rollback;
```

A failed assertion must fail the test; do not interpret ROLLBACK or an empty RPC result as success. Roll back the connection after any exception. Configure the runner to stop on errors. Run through the real authenticated Data API too: the first HTTP response must contain the same fields/items; transport response loss followed by replay of the exact request UUID/payload must preserve the counts above.

## Additional required cases

- Zero advance, false confirmation, null method/reference: immediate JSON has paid_amount=0, unpaid status, all items; retry leaves zero payment rows.
- Positive advance without confirmation or valid method: RPC fails; no order, items or payment rows persist. A changed amount, method or confirmation under an existing request UUID fails without changing counts.
- Two concurrent authenticated requests with the same UUID/payload at READ COMMITTED: hold session A's transaction open after RPC; session B must wait on the advisory lock. Commit A; B must return the same complete order without duplicate items/payment. Roll back B, then remove fixtures only through approved isolated-test cleanup. Also test A rolling back: B must create exactly one complete order. At stricter isolation levels, handle serialization failures by retrying the entire transaction with the same request UUID.
- Seller B cannot fetch A's order/items/payments or create orders referencing A's customer/products. Replaying A's request UUID as B must fail without returning A's JSON. Anonymous RPC access and direct authenticated helper execution must fail.

## Snapshot review

ht_create_order is a default-VOLATILE PL/pgSQL function. Order and item inserts are separate completed statements before ht_order_json is called; the advance insert also precedes the response. The now-VOLATILE SQL helper takes a fresh snapshot for its SELECT, which includes its item aggregation. Its retry branch uses the same helper after the advisory lock and existing-order check. No STABLE helper or data-modifying CTE remains in this response path. ht_record_payment returns its INSERT ... RETURNING row directly and does not depend on this helper. This is source review, not a substitute for running the database cases above.
