-- REVIEW ONLY. Do not execute without the project owner's approval.
-- Adds business tables to the existing sellers/expenses/delivery_records project.
-- Does not replace existing tables, RLS policies, or data. No seed/demo rows.
-- Expected starting state: none of the five teammate business tables exists.
-- If any exists, this migration STOPS; inspect and reconcile it first.
begin;

do $$
begin
  if to_regclass('public.sellers') is null or to_regclass('public.delivery_records') is null or to_regclass('public.expenses') is null then
    raise exception 'Required existing tables are missing. Stop and inspect the schema.';
  end if;
  if exists (select 1 from information_schema.tables where table_schema='public'
      and table_name in ('customers','products','orders','order_items','payments')) then
    raise exception 'Business tables already exist. Do not overlay teammate SQL; reconcile schema, policies and triggers first.';
  end if;
end $$;

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.sellers(id),
  name text not null check (length(btrim(name)) > 0),
  phone text not null check (phone ~ '^\+?[0-9]{10,13}$'),
  address text,
  trust_score integer not null default 50 check (trust_score between 0 and 100),
  blocked boolean not null default false,
  created_at timestamptz not null default now(),
  unique(seller_id,phone), unique(id,seller_id)
);
create table public.products (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.sellers(id),
  name text not null check (length(btrim(name)) > 0),
  cost_price integer not null check (cost_price >= 0),
  sell_price integer not null check (sell_price >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique(id,seller_id)
);
create table public.orders (
  id uuid primary key,
  seller_id uuid not null references public.sellers(id),
  customer_id uuid not null,
  customer_name text not null,
  customer_phone text not null,
  status text not null default 'new' check (status in ('new','confirmed','packed','delivered','cancelled')),
  delivery_method text not null check (delivery_method in ('courier','pickup_point','customer_collects','seller_delivers')),
  delivery_address text,
  delivery_cost integer not null check(delivery_cost >= 0),
  other_cost integer not null check(other_cost >= 0),
  advance_amount integer not null check(advance_amount >= 0),
  paid_amount integer not null default 0 check(paid_amount >= 0),
  total integer not null check(total > 0),
  payment_status text not null default 'unpaid' check(payment_status in ('unpaid','partial','paid')),
  risk_score integer not null default 0 check(risk_score between 0 and 100),
  risk_level text not null default 'low' check(risk_level in ('low','medium','high')),
  risk_reasons text[] not null default '{}',
  notes text,
  created_at timestamptz not null default now(),
  delivered_at timestamptz,
  payment_due_at timestamptz default (now() + interval '7 days'),
  delivery_due_at timestamptz default (now() + interval '3 days'),
  request_payload jsonb not null,
  unique(id,seller_id),
  foreign key(customer_id,seller_id) references public.customers(id,seller_id),
  check(advance_amount <= paid_amount and paid_amount <= total),
  check((status='delivered') = (delivered_at is not null))
);
create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null,
  order_id uuid not null,
  product_id uuid not null,
  product_name text not null,
  quantity integer not null check(quantity > 0),
  unit_price integer not null check(unit_price >= 0),
  unit_cost integer not null check(unit_cost >= 0),
  foreign key(order_id,seller_id) references public.orders(id,seller_id),
  foreign key(product_id,seller_id) references public.products(id,seller_id)
);
create table public.payments (
  id uuid primary key,
  seller_id uuid not null references public.sellers(id),
  order_id uuid not null,
  amount integer not null check(amount > 0),
  method text not null check(method in ('cash','jazzcash','easypaisa','bank','other')),
  reference text,
  kind text not null default 'collection' check(kind in ('advance','collection')),
  created_at timestamptz not null default now(),
  foreign key(order_id,seller_id) references public.orders(id,seller_id)
);
-- A single advance writer exists: ht_create_order. There is NO advance trigger.
create unique index ht_one_advance_per_order on public.payments(order_id) where kind='advance';
create index ht_customers_seller on public.customers(seller_id);
create index ht_products_seller on public.products(seller_id);
create index ht_orders_seller_created on public.orders(seller_id,created_at desc);
create index ht_orders_customer on public.orders(customer_id,seller_id);
create index ht_order_items_order on public.order_items(order_id,seller_id);
create index ht_order_items_product on public.order_items(product_id,seller_id);
create index ht_payments_order on public.payments(order_id,seller_id);
create index ht_payments_seller_created on public.payments(seller_id,created_at desc);
create index ht_orders_due on public.orders(seller_id,payment_due_at,delivery_due_at);

alter table public.customers enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payments enable row level security;
create policy ht_customer_read on public.customers for select to authenticated using(seller_id=(select auth.uid()));
create policy ht_customer_insert on public.customers for insert to authenticated with check(seller_id=(select auth.uid()) and trust_score=50);
create policy ht_customer_update on public.customers for update to authenticated using(seller_id=(select auth.uid())) with check(seller_id=(select auth.uid()));
create policy ht_product_read on public.products for select to authenticated using(seller_id=(select auth.uid()));
create policy ht_product_insert on public.products for insert to authenticated with check(seller_id=(select auth.uid()));
create policy ht_product_update on public.products for update to authenticated using(seller_id=(select auth.uid())) with check(seller_id=(select auth.uid()));
create policy ht_order_read on public.orders for select to authenticated using(seller_id=(select auth.uid()));
create policy ht_item_read on public.order_items for select to authenticated using(seller_id=(select auth.uid()));
create policy ht_payment_read on public.payments for select to authenticated using(seller_id=(select auth.uid()));
-- Remove default grants on NEW tables only. No changes to existing-table grants.
revoke all on public.customers,public.products,public.orders,public.order_items,public.payments from public,anon,authenticated;
grant select on public.customers,public.products,public.orders,public.order_items,public.payments to authenticated;
grant insert(seller_id,name,phone,address) on public.customers to authenticated;
grant update(name,phone,address,blocked) on public.customers to authenticated;
grant insert(seller_id,name,cost_price,sell_price,active) on public.products to authenticated;
grant update(name,cost_price,sell_price,active) on public.products to authenticated;

-- Internal helper. Not callable through the authenticated Data API.
create function public.ht_order_json(p_id uuid) returns jsonb
-- Fresh snapshot: called after order/item inserts within ht_create_order.
language sql volatile security invoker set search_path=''
as $$
 select to_jsonb(o) - 'request_payload' || jsonb_build_object('order_items',
   coalesce((select jsonb_agg(to_jsonb(i) order by i.id) from public.order_items i
     where i.order_id=o.id and i.seller_id=o.seller_id),'[]'::jsonb))
 from public.orders o where o.id=p_id and o.seller_id=auth.uid()
$$;

create function public.ht_create_order(
 p_request_id uuid,p_customer_id uuid,p_items jsonb,p_delivery_method text,
 p_address text,p_delivery_cost integer,p_other_cost integer,p_advance integer,p_notes text,
 p_advance_confirmed boolean,p_advance_method text,p_advance_reference text
) returns jsonb language plpgsql security definer set search_path=''
as $$
declare
 v_seller uuid := auth.uid(); v_customer public.customers%rowtype;
 v_product public.products%rowtype; v_item jsonb; v_payload jsonb;
 v_existing public.orders%rowtype; v_qty integer; v_price integer;
 v_total bigint := 0; v_score integer := 0; v_count integer; v_cancel integer;
 v_seller_count integer; v_average numeric; v_reasons text[] := '{}';
begin
 if v_seller is null then raise exception 'Authentication required'; end if;
 if p_request_id is null or p_customer_id is null or p_items is null
   or jsonb_typeof(p_items)<>'array' then raise exception 'Invalid order request'; end if;
 if jsonb_array_length(p_items) not between 1 and 100
   or p_delivery_cost is null or p_other_cost is null or p_advance is null
   or least(p_delivery_cost,p_other_cost,p_advance)<0
   or p_delivery_method is null or p_delivery_method not in ('courier','pickup_point','customer_collects','seller_delivers')
   then raise exception 'Invalid order inputs'; end if;
 if p_advance>0 and (p_advance_confirmed is distinct from true or p_advance_method is null
   or p_advance_method not in ('cash','jazzcash','easypaisa','bank','other')) then
   raise exception 'Confirm actual advance collection and select its payment method';
 end if;
 if p_advance=0 and (p_advance_confirmed is distinct from false or p_advance_method is not null or p_advance_reference is not null) then
   raise exception 'No payment details allowed without a collected advance';
 end if;
 v_payload := jsonb_build_object('customer',p_customer_id,'items',p_items,'method',p_delivery_method,
   'address',p_address,'delivery_cost',p_delivery_cost,'other_cost',p_other_cost,'advance',p_advance,'notes',p_notes,'advance_confirmed',p_advance_confirmed,'advance_method',p_advance_method,'advance_reference',p_advance_reference);
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_seller::text||p_request_id::text,0));
 select * into v_existing from public.orders where id=p_request_id;
 if found then
   if v_existing.seller_id<>v_seller or v_existing.request_payload<>v_payload then
     raise exception 'Request identifier conflict; refresh before entering a different order';
   end if;
   return public.ht_order_json(p_request_id);
 end if;
 select * into v_customer from public.customers where id=p_customer_id and seller_id=v_seller for share;
 if not found or v_customer.blocked then raise exception 'Select an active customer belonging to your account'; end if;
 -- Validate every item before any write. All money uses integer rupees.
 for v_item in select value from jsonb_array_elements(p_items) loop
   if jsonb_typeof(v_item->'quantity')<>'number' or jsonb_typeof(v_item->'unit_price')<>'number'
     or (v_item->>'quantity') !~ '^[0-9]+$' or (v_item->>'unit_price') !~ '^[0-9]+$'
     then raise exception 'Quantities/prices must be whole numbers'; end if;
   v_qty := (v_item->>'quantity')::integer; v_price := (v_item->>'unit_price')::integer;
   if v_qty is null or v_price is null or v_qty<=0 or v_price<0 then raise exception 'Invalid item'; end if;
   select * into v_product from public.products where id=(v_item->>'product_id')::uuid and seller_id=v_seller and active for share;
   if not found then raise exception 'Select active products belonging to your account'; end if;
   v_total := v_total + v_qty::bigint*v_price;
 end loop;
 v_total := v_total+p_delivery_cost;
 if v_total<=0 or v_total>2147483647 or p_advance>v_total then raise exception 'Invalid order total/advance'; end if;
 select count(*),count(*) filter(where status='cancelled') into v_count,v_cancel
   from public.orders where customer_id=p_customer_id and seller_id=v_seller;
 select count(*),coalesce(avg(total),0) into v_seller_count,v_average from public.orders where seller_id=v_seller;
 if v_count=0 then v_score:=v_score+30; v_reasons:=array_append(v_reasons,'New customer (+30)'); end if;
 if v_customer.trust_score<40 then v_score:=v_score+30; v_reasons:=array_append(v_reasons,'Trust below 40 (+30)'); end if;
 if v_cancel>=2 then v_score:=v_score+20; v_reasons:=array_append(v_reasons,'Repeated cancellations (+20)'); end if;
 if (v_seller_count<5 and v_total>5000) or (v_seller_count>=5 and v_total>2*v_average) then
   v_score:=v_score+25; v_reasons:=array_append(v_reasons,'Order exceeds normal value (+25)'); end if;
 if p_advance=0 then v_score:=v_score+20; v_reasons:=array_append(v_reasons,'No advance (+20)'); end if;
 if length(btrim(coalesce(p_address,v_customer.address,'')))<15 then
   v_score:=v_score+15; v_reasons:=array_append(v_reasons,'Short or missing address (+15)'); end if;
 v_score:=least(100,v_score);
 insert into public.orders(id,seller_id,customer_id,customer_name,customer_phone,
   delivery_method,delivery_address,delivery_cost,other_cost,advance_amount,paid_amount,total,
   payment_status,risk_score,risk_level,risk_reasons,notes,request_payload)
 values(p_request_id,v_seller,p_customer_id,v_customer.name,v_customer.phone,
   p_delivery_method,coalesce(p_address,v_customer.address),p_delivery_cost,p_other_cost,p_advance,p_advance,v_total,
   case when p_advance=v_total then 'paid' when p_advance>0 then 'partial' else 'unpaid' end,
   v_score,case when v_score>=60 then 'high' when v_score>=30 then 'medium' else 'low' end,v_reasons,p_notes,v_payload);
 for v_item in select value from jsonb_array_elements(p_items) loop
   select * into strict v_product from public.products where id=(v_item->>'product_id')::uuid and seller_id=v_seller;
   insert into public.order_items(seller_id,order_id,product_id,product_name,quantity,unit_price,unit_cost)
     values(v_seller,p_request_id,v_product.id,v_product.name,(v_item->>'quantity')::integer,(v_item->>'unit_price')::integer,v_product.cost_price);
 end loop;
 if p_advance>0 then
   insert into public.payments(id,seller_id,order_id,amount,method,reference,kind)
     values(gen_random_uuid(),v_seller,p_request_id,p_advance,p_advance_method,p_advance_reference,'advance');
 end if;
 return public.ht_order_json(p_request_id);
end $$;

create function public.ht_record_payment(p_request_id uuid,p_order_id uuid,p_amount integer,p_method text,p_reference text)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare v_seller uuid:=auth.uid(); v_order public.orders%rowtype; v_existing public.payments%rowtype;
begin
 if v_seller is null then raise exception 'Authentication required'; end if;
 if p_request_id is null or p_amount is null or p_amount<=0 or p_method is null
   or p_method not in ('cash','jazzcash','easypaisa','bank','other') then raise exception 'Invalid payment'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_seller::text||p_request_id::text,0));
 select * into v_order from public.orders where id=p_order_id and seller_id=v_seller for update;
 if not found then raise exception 'Order unavailable'; end if;
 select * into v_existing from public.payments where id=p_request_id;
 if found then
   if v_existing.seller_id<>v_seller or v_existing.order_id<>p_order_id or v_existing.amount<>p_amount
     or v_existing.method<>p_method or v_existing.reference is distinct from p_reference then raise exception 'Payment request identifier conflict'; end if;
   return to_jsonb(v_existing);
 end if;
 if v_order.status='cancelled' or p_amount>v_order.total-v_order.paid_amount then raise exception 'Payment exceeds outstanding balance or order is cancelled'; end if;
 insert into public.payments(id,seller_id,order_id,amount,method,reference)
   values(p_request_id,v_seller,p_order_id,p_amount,p_method,p_reference) returning * into v_existing;
 update public.orders set paid_amount=paid_amount+p_amount,
   payment_status=case when paid_amount+p_amount=total then 'paid' else 'partial' end where id=p_order_id and seller_id=v_seller;
 return to_jsonb(v_existing);
end $$;

create function public.ht_set_order_status(p_order_id uuid,p_status text)
returns void language plpgsql security definer set search_path=''
as $$
declare v_seller uuid:=auth.uid(); v_order public.orders%rowtype;
begin
 if v_seller is null then raise exception 'Authentication required'; end if;
 -- Serialize trust recomputation for the same customer before locking the order.
 perform 1 from public.customers c join public.orders o on o.customer_id=c.id and o.seller_id=c.seller_id
   where o.id=p_order_id and o.seller_id=v_seller for update of c;
 select * into v_order from public.orders where id=p_order_id and seller_id=v_seller for update;
 if not found then raise exception 'Order unavailable'; end if;
 if p_status=v_order.status then return; end if;
 if p_status is null or not (
   (v_order.status='new' and p_status='confirmed') or (v_order.status='confirmed' and p_status='packed')
   or (v_order.status='packed' and p_status='delivered')
   or (v_order.status in ('new','confirmed','packed') and p_status='cancelled')) then raise exception 'Invalid order status transition'; end if;
 if p_status='cancelled' and v_order.paid_amount>0 then raise exception 'Recorded payments require a reviewed refund workflow before cancellation'; end if;
 update public.orders set status=p_status,delivered_at=case when p_status='delivered' then now() else null end
   where id=p_order_id and seller_id=v_seller;
 update public.customers c set trust_score=greatest(0,least(100,50+
   (select (10*count(*) filter(where status='delivered')-15*count(*) filter(where status='cancelled'))::integer
      from public.orders where customer_id=c.id and seller_id=v_seller)))
   where c.id=v_order.customer_id and c.seller_id=v_seller;
end $$;

create function public.ht_set_due_dates(p_order_id uuid,p_payment_due timestamptz,p_delivery_due timestamptz)
returns void language plpgsql security definer set search_path=''
as $$
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 update public.orders set payment_due_at=p_payment_due,delivery_due_at=p_delivery_due where id=p_order_id and seller_id=auth.uid();
 if not found then raise exception 'Order unavailable'; end if;
end $$;

revoke all on function public.ht_order_json(uuid) from public,anon,authenticated;
revoke all on function public.ht_create_order(uuid,uuid,jsonb,text,text,integer,integer,integer,text,boolean,text,text) from public,anon,authenticated;
revoke all on function public.ht_record_payment(uuid,uuid,integer,text,text) from public,anon,authenticated;
revoke all on function public.ht_set_order_status(uuid,text) from public,anon,authenticated;
revoke all on function public.ht_set_due_dates(uuid,timestamptz,timestamptz) from public,anon,authenticated;
grant execute on function public.ht_create_order(uuid,uuid,jsonb,text,text,integer,integer,integer,text,boolean,text,text) to authenticated;
grant execute on function public.ht_record_payment(uuid,uuid,integer,text,text) to authenticated;
grant execute on function public.ht_set_order_status(uuid,text) to authenticated;
grant execute on function public.ht_set_due_dates(uuid,timestamptz,timestamptz) to authenticated;

-- Preserve existing standalone delivery history and existing delivery RLS.
-- Preserve existing columns and records. Stop on incompatible metadata or old links.
do $$
begin
 if not exists (select 1 from information_schema.columns where table_schema='public'
   and table_name='delivery_records' and column_name='seller_id' and udt_name='uuid' and is_nullable='NO') then
   raise exception 'delivery_records requires non-null UUID seller_id; review schema';
 end if;
 if exists (select 1 from information_schema.columns where table_schema='public'
   and table_name='delivery_records' and column_name='order_id') then
   if not exists (select 1 from information_schema.columns where table_schema='public'
     and table_name='delivery_records' and column_name='order_id' and udt_name='uuid'
     and is_nullable='YES' and column_default is null) then
     raise exception 'Existing order_id must be nullable UUID with no default; review compatibility';
   end if;
   if exists (select 1 from public.delivery_records where order_id is not null) then
     raise exception 'Existing delivery order links require reconciliation; no records changed';
   end if;
 end if;
end $$;
alter table public.delivery_records add column if not exists order_id uuid;
alter table public.delivery_records add constraint ht_delivery_same_seller_order
 foreign key(order_id,seller_id) references public.orders(id,seller_id);
create index ht_delivery_order on public.delivery_records(order_id,seller_id);
notify pgrst,'reload schema';
commit;
