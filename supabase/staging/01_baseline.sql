-- REVIEW ONLY: verified HerTrust-AI-Test project ONLY. No hosted execution authorized.
-- Reconstructed from reference_schema_metadata.json, supplied 11 November 2026.
-- Run as postgres on a fresh test project. Contains no application records.
begin;
set local search_path=public,pg_catalog;
do $$ begin
 if current_user <> 'postgres' then raise exception 'Run as test-project postgres owner'; end if;
 if exists(select 1 from information_schema.tables where table_schema='public'
 and table_name in ('sellers','expenses','delivery_records','customers','products','orders','order_items','payments')) then
 raise exception 'Expected fresh staging schema; inspect before proceeding'; end if;
end $$;
create table public.sellers (
 "id" uuid not null,
 "name" text not null,
 "phone" text,
 "language" text default 'en'::text,
 "trusted_contact_name" text,
 "trusted_contact_phone" text,
 "created_at" timestamp with time zone default now(),
 constraint "sellers_id_fkey" FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE,
 constraint "sellers_pkey" PRIMARY KEY (id)
);
alter table public.sellers enable row level security;
alter table public.sellers no force row level security;
create policy "Create own profile" on public.sellers as PERMISSIVE for INSERT to authenticated with check ((( SELECT auth.uid() AS uid) = id));
create policy "Update own profile" on public.sellers as PERMISSIVE for UPDATE to authenticated using ((( SELECT auth.uid() AS uid) = id)) with check ((( SELECT auth.uid() AS uid) = id));
create policy "View own profile" on public.sellers as PERMISSIVE for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = id));
create table public.expenses (
 "id" uuid default gen_random_uuid() not null,
 "seller_id" uuid not null,
 "category" text not null,
 "amount" integer not null,
 "note" text,
 "spent_on" date default CURRENT_DATE not null,
 constraint "expenses_amount_check" CHECK (amount > 0),
 constraint "expenses_pkey" PRIMARY KEY (id),
 constraint "expenses_seller_id_fkey" FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE
);
alter table public.expenses enable row level security;
alter table public.expenses no force row level security;
create policy "Add own expenses" on public.expenses as PERMISSIVE for INSERT to authenticated with check ((( SELECT auth.uid() AS uid) = seller_id));
create policy "Delete own expenses" on public.expenses as PERMISSIVE for DELETE to authenticated using ((( SELECT auth.uid() AS uid) = seller_id));
create policy "Update own expenses" on public.expenses as PERMISSIVE for UPDATE to authenticated using ((( SELECT auth.uid() AS uid) = seller_id)) with check ((( SELECT auth.uid() AS uid) = seller_id));
create policy "View own expenses" on public.expenses as PERMISSIVE for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = seller_id));
create table public.delivery_records (
 "id" uuid default gen_random_uuid() not null,
 "seller_id" uuid not null,
 "customer_name" text not null,
 "customer_phone" text not null,
 "delivery_address" text not null,
 "order_items" text not null,
 "delivery_time" timestamp with time zone not null,
 "delivery_method" text default 'Courier or rider'::text not null,
 "completed_steps" integer[] default '{}'::integer[] not null,
 "created_at" timestamp with time zone default now() not null,
 constraint "delivery_records_pkey" PRIMARY KEY (id),
 constraint "delivery_records_seller_id_fkey" FOREIGN KEY (seller_id) REFERENCES auth.users(id) ON DELETE CASCADE
);
alter table public.delivery_records enable row level security;
alter table public.delivery_records no force row level security;
create policy "delivery_delete_own" on public.delivery_records as PERMISSIVE for DELETE to authenticated using ((( SELECT auth.uid() AS uid) = seller_id));
create policy "delivery_insert_own" on public.delivery_records as PERMISSIVE for INSERT to authenticated with check ((( SELECT auth.uid() AS uid) = seller_id));
create policy "delivery_select_own" on public.delivery_records as PERMISSIVE for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = seller_id));
create policy "delivery_update_own" on public.delivery_records as PERMISSIVE for UPDATE to authenticated using ((( SELECT auth.uid() AS uid) = seller_id)) with check ((( SELECT auth.uid() AS uid) = seller_id));
CREATE INDEX idx_delivery_records_seller_id ON public.delivery_records USING btree (seller_id);
-- Clear default client/service grants on NEW staging tables only, then match ACLs.
revoke all on public.sellers,public.expenses,public.delivery_records from public,anon,authenticated,service_role;
grant all privileges on public.sellers,public.expenses,public.delivery_records to postgres,service_role;
grant select,insert,update on public.sellers to authenticated;
grant select,insert,update,delete on public.expenses,public.delivery_records to authenticated;
-- No custom triggers, extra indexes, order_id column or fixture rows in the baseline.
commit;