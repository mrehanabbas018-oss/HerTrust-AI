-- READ ONLY. Test project fpqjljndeuxnukxyvghp ONLY. Execute after approval.
-- Run as postgres to avoid RLS hiding leaked test rows.
select current_user as checked_as,
 current_user='postgres' as owner_check,
 to_regnamespace('ht_stage_checks') is null as helper_schema_removed,
 (select count(*) from public.orders where seller_id in
 ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002'))=0 as regression_orders_absent,
 (select count(*) from public.order_items where seller_id in
 ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002'))=0 as regression_items_absent,
 (select count(*) from public.payments where seller_id in
 ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002'))=0 as regression_payments_absent,
 (select count(*) from public.delivery_records where seller_id in
 ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002'))=0 as regression_deliveries_absent,
 (select count(*) from public.sellers where id in
 ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002'))=2 as committed_sellers_retained,
 (select count(*) from public.customers where seller_id in
 ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002'))=2 as committed_customers_retained,
 (select count(*) from public.products where seller_id in
 ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002'))=3 as committed_products_retained;
-- Before concurrency starts: every boolean must be true.
