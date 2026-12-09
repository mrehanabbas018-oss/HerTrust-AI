-- REVIEW ONLY. HerTrust-AI-Test only, AFTER baseline and business migration.
-- Synthetic SQL-only auth identities: no passwords, tokens or real login accounts.
-- Deliberately committed for two-connection concurrency tests. Not rerunnable.
begin;
insert into auth.users(id,aud,role,email,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
values
 ('aa000000-0000-4000-8000-000000000001','authenticated','authenticated','seller-a@hertrust-test.invalid','{}','{}',now(),now()),
 ('aa000000-0000-4000-8000-000000000002','authenticated','authenticated','seller-b@hertrust-test.invalid','{}','{}',now(),now());
insert into public.sellers(id,name) values
 ('aa000000-0000-4000-8000-000000000001','Dummy seller A'),
 ('aa000000-0000-4000-8000-000000000002','Dummy seller B');
insert into public.customers(id,seller_id,name,phone,address) values
 ('bb000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000001','Dummy A','03000000001','Synthetic test street address A'),
 ('bb000000-0000-4000-8000-000000000002','aa000000-0000-4000-8000-000000000002','Dummy B','03000000002','Synthetic test street address B');
insert into public.products(id,seller_id,name,cost_price,sell_price) values
 ('cc000000-0000-4000-8000-000000000001','aa000000-0000-4000-8000-000000000001','Dummy P1',400,1000),
 ('cc000000-0000-4000-8000-000000000002','aa000000-0000-4000-8000-000000000001','Dummy P2',100,250),
 ('cc000000-0000-4000-8000-000000000003','aa000000-0000-4000-8000-000000000002','Dummy P3',100,250);
commit;
