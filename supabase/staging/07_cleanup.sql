-- REVIEW ONLY. DESTRUCTIVE TO DUMMY FIXTURES. HerTrust-AI-Test ONLY.
-- Approve separately; close both concurrency transactions before cleanup.
-- Removes ONLY reserved dummy seller identities and their test records.
begin;
delete from public.delivery_records where seller_id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from public.payments where seller_id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from public.order_items where seller_id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from public.orders where seller_id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from public.customers where seller_id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from public.products where seller_id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from public.expenses where seller_id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from public.sellers where id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
delete from auth.users where id in ('aa000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000002');
commit;
