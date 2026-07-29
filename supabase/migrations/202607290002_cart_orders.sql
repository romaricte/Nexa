create table if not exists public.carts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  shop_id uuid not null references public.shops(id),
  version bigint not null default 0 check (version >= 0),
  status text not null default 'active'
    check (status in ('active', 'converted', 'abandoned')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists carts_one_active_per_user_idx
  on public.carts(user_id) where status = 'active';
create index if not exists carts_shop_status_idx
  on public.carts(shop_id, status);

create table if not exists public.cart_items (
  cart_id uuid not null references public.carts(id) on delete cascade,
  variant_id uuid not null
    references public.product_variants(id) on delete restrict,
  quantity integer not null check (quantity between 1 and 99),
  price_seen_minor bigint not null check (price_seen_minor >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (cart_id, variant_id)
);

create table if not exists public.checkout_quotes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  cart_id uuid not null references public.carts(id),
  cart_version bigint not null,
  fulfillment_type text not null
    check (fulfillment_type in ('pickup', 'delivery')),
  address_id uuid references public.addresses(id),
  subtotal_minor bigint not null check (subtotal_minor >= 0),
  discount_minor bigint not null default 0 check (discount_minor >= 0),
  service_fee_minor bigint not null check (service_fee_minor >= 0),
  delivery_fee_minor bigint not null check (delivery_fee_minor >= 0),
  total_minor bigint not null check (total_minor >= 0),
  conflicts jsonb not null default '[]'::jsonb,
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists checkout_quotes_user_created_idx
  on public.checkout_quotes(user_id, created_at desc);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  public_number text not null unique,
  user_id uuid not null references public.profiles(id),
  shop_id uuid not null references public.shops(id),
  status text not null
    check (
      status in (
        'draft', 'awaiting_payment', 'confirmed', 'accepted', 'preparing',
        'ready_for_pickup', 'picked_up', 'delivering', 'delivered',
        'cancelled', 'rejected', 'payment_failed', 'refunded'
      )
    ),
  fulfillment_type text not null
    check (fulfillment_type in ('pickup', 'delivery')),
  address_snapshot jsonb,
  subtotal_minor bigint not null check (subtotal_minor >= 0),
  discount_minor bigint not null default 0 check (discount_minor >= 0),
  service_fee_minor bigint not null check (service_fee_minor >= 0),
  delivery_fee_minor bigint not null check (delivery_fee_minor >= 0),
  total_minor bigint not null check (total_minor >= 0),
  version bigint not null default 1 check (version >= 1),
  reservation_expires_at timestamptz not null,
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, idempotency_key)
);

create index if not exists orders_user_created_idx
  on public.orders(user_id, created_at desc);
create index if not exists orders_shop_status_created_idx
  on public.orders(shop_id, status, created_at);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  variant_id uuid not null references public.product_variants(id),
  product_name text not null,
  variant_name text not null,
  sku text not null,
  quantity integer not null check (quantity between 1 and 99),
  unit_price_minor bigint not null check (unit_price_minor >= 0),
  created_at timestamptz not null default now(),
  unique (order_id, variant_id)
);

create table if not exists public.order_status_events (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  from_status text,
  to_status text not null,
  actor_id uuid references public.profiles(id),
  actor_label text not null,
  reason text,
  created_at timestamptz not null default now()
);

create index if not exists order_status_events_order_created_idx
  on public.order_status_events(order_id, created_at);

create table if not exists public.stock_reservations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  variant_id uuid not null references public.product_variants(id),
  quantity integer not null check (quantity > 0),
  status text not null default 'active'
    check (status in ('active', 'captured', 'released', 'expired')),
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (order_id, variant_id)
);

create index if not exists stock_reservations_expiry_idx
  on public.stock_reservations(status, expires_at);

alter table public.carts enable row level security;
alter table public.cart_items enable row level security;
alter table public.checkout_quotes enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.order_status_events enable row level security;
alter table public.stock_reservations enable row level security;

create policy "carts_owner_all"
  on public.carts for all
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "cart_items_owner_all"
  on public.cart_items for all
  to authenticated
  using (
    exists (
      select 1 from public.carts
      where carts.id = cart_items.cart_id
        and carts.user_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.carts
      where carts.id = cart_items.cart_id
        and carts.user_id = (select auth.uid())
    )
  );

create policy "checkout_quotes_owner_read"
  on public.checkout_quotes for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "orders_participant_read"
  on public.orders for select
  to authenticated
  using (
    user_id = (select auth.uid())
    or public.is_shop_member(shop_id)
  );

create policy "order_items_participant_read"
  on public.order_items for select
  to authenticated
  using (
    exists (
      select 1 from public.orders
      where orders.id = order_items.order_id
        and (
          orders.user_id = (select auth.uid())
          or public.is_shop_member(orders.shop_id)
        )
    )
  );

create policy "order_events_participant_read"
  on public.order_status_events for select
  to authenticated
  using (
    exists (
      select 1 from public.orders
      where orders.id = order_status_events.order_id
        and (
          orders.user_id = (select auth.uid())
          or public.is_shop_member(orders.shop_id)
        )
    )
  );

create or replace function public.release_expired_stock_reservations()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  released_count integer := 0;
begin
  with expired as (
    update public.stock_reservations
      set status = 'expired', updated_at = now()
      where status = 'active' and expires_at <= now()
      returning variant_id, quantity
  ),
  grouped as (
    select variant_id, sum(quantity)::integer as quantity
    from expired
    group by variant_id
  )
  update public.product_variants variants
    set stock_available = variants.stock_available + grouped.quantity,
        updated_at = now()
    from grouped
    where variants.id = grouped.variant_id;

  get diagnostics released_count = row_count;
  return released_count;
end;
$$;

create or replace function public.sync_cart(
  p_shop_id uuid,
  p_client_version bigint,
  p_items jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_cart public.carts;
  valid_count integer;
begin
  if auth.uid() is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if jsonb_typeof(p_items) <> 'array' then
    raise exception 'VALIDATION_ERROR';
  end if;

  select * into current_cart
  from public.carts
  where user_id = auth.uid() and status = 'active'
  for update;

  if current_cart.id is null then
    insert into public.carts (user_id, shop_id)
    values (auth.uid(), p_shop_id)
    returning * into current_cart;
  elsif current_cart.version > p_client_version then
    raise exception 'CART_VERSION_CONFLICT:%', current_cart.version;
  end if;

  if current_cart.shop_id <> p_shop_id then
    delete from public.cart_items where cart_id = current_cart.id;
    update public.carts set shop_id = p_shop_id where id = current_cart.id;
  end if;

  select count(*) into valid_count
  from jsonb_array_elements(p_items) item
  join public.product_variants variant
    on variant.id = (item ->> 'variant_id')::uuid
  join public.products product on product.id = variant.product_id
  join public.shops shop on shop.id = product.shop_id
  where product.shop_id = p_shop_id
    and product.status = 'active'
    and shop.status = 'active'
    and variant.is_active
    and (item ->> 'quantity')::integer between 1 and 99;

  if valid_count <> jsonb_array_length(p_items) then
    raise exception 'CART_ITEM_INVALID';
  end if;

  delete from public.cart_items where cart_id = current_cart.id;
  insert into public.cart_items (
    cart_id,
    variant_id,
    quantity,
    price_seen_minor
  )
  select
    current_cart.id,
    (item ->> 'variant_id')::uuid,
    (item ->> 'quantity')::integer,
    (item ->> 'price_seen_minor')::bigint
  from jsonb_array_elements(p_items) item;

  update public.carts
    set version = greatest(version + 1, p_client_version),
        status = 'active',
        updated_at = now()
    where id = current_cart.id;
end;
$$;

create or replace function public.clear_cart()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.carts
    set status = 'abandoned', version = version + 1, updated_at = now()
    where user_id = auth.uid() and status = 'active';
end;
$$;

create or replace function public.quote_checkout(
  p_cart_version bigint,
  p_fulfillment_type text,
  p_address_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_cart public.carts;
  quote_id uuid := gen_random_uuid();
  subtotal bigint := 0;
  discount_value bigint := 0;
  service_fee bigint := 0;
  delivery_fee bigint := 0;
  conflict_list jsonb := '[]'::jsonb;
  quote_expiry timestamptz := now() + interval '5 minutes';
begin
  perform public.release_expired_stock_reservations();

  if p_fulfillment_type not in ('pickup', 'delivery') then
    raise exception 'VALIDATION_ERROR';
  end if;
  if p_fulfillment_type = 'delivery' and not exists (
    select 1 from public.addresses
    where id = p_address_id and user_id = auth.uid()
  ) then
    raise exception 'ADDRESS_REQUIRED';
  end if;

  select * into current_cart
  from public.carts
  where user_id = auth.uid() and status = 'active';

  if current_cart.id is null then
    raise exception 'CART_EMPTY';
  end if;
  if current_cart.version <> p_cart_version then
    raise exception 'CART_VERSION_CONFLICT:%', current_cart.version;
  end if;

  select coalesce(sum(item.quantity * variant.price_minor), 0)
    into subtotal
  from public.cart_items item
  join public.product_variants variant on variant.id = item.variant_id
  where item.cart_id = current_cart.id;

  select coalesce(jsonb_agg(conflict), '[]'::jsonb)
    into conflict_list
  from (
    select jsonb_build_object(
      'type',
        case
          when not variant.is_active or product.status <> 'active'
            then 'unavailable'
          when item.quantity > variant.stock_available then 'stock_reduced'
          else 'price_changed'
        end,
      'variant_id', variant.id,
      'product_name', product.name,
      'message',
        case
          when not variant.is_active or product.status <> 'active'
            then product.name || ' n''est plus disponible.'
          when item.quantity > variant.stock_available
            then 'Le stock de ' || product.name || ' a diminué.'
          else 'Le prix de ' || product.name || ' a changé.'
        end,
      'previous_price_minor', item.price_seen_minor,
      'current_price_minor', variant.price_minor,
      'requested_quantity', item.quantity,
      'available_quantity', variant.stock_available
    ) as conflict
    from public.cart_items item
    join public.product_variants variant on variant.id = item.variant_id
    join public.products product on product.id = variant.product_id
    where item.cart_id = current_cart.id
      and (
        not variant.is_active
        or product.status <> 'active'
        or item.quantity > variant.stock_available
        or item.price_seen_minor <> variant.price_minor
      )
  ) conflicts;

  service_fee := case when subtotal = 0 then 0 else (subtotal * 5 + 99) / 100 end;
  delivery_fee := case when p_fulfillment_type = 'delivery' then 1500 else 0 end;

  insert into public.checkout_quotes (
    id, user_id, cart_id, cart_version, fulfillment_type, address_id,
    subtotal_minor, discount_minor, service_fee_minor, delivery_fee_minor,
    total_minor, conflicts, expires_at
  )
  values (
    quote_id, auth.uid(), current_cart.id, current_cart.version,
    p_fulfillment_type, p_address_id, subtotal, discount_value, service_fee,
    delivery_fee, subtotal - discount_value + service_fee + delivery_fee,
    conflict_list, quote_expiry
  );

  return jsonb_build_object(
    'quote_id', quote_id,
    'subtotal_minor', subtotal,
    'discount_minor', discount_value,
    'service_fee_minor', service_fee,
    'delivery_fee_minor', delivery_fee,
    'total_minor', subtotal - discount_value + service_fee + delivery_fee,
    'conflicts', conflict_list,
    'expires_at', quote_expiry
  );
end;
$$;

create or replace function public.create_order_from_cart(
  p_quote_id uuid,
  p_cart_version bigint,
  p_fulfillment_type text,
  p_address_id uuid,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  existing_order public.orders;
  selected_quote public.checkout_quotes;
  current_cart public.carts;
  created_order public.orders;
  address_data jsonb;
  insufficient_product text;
begin
  if auth.uid() is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  perform public.release_expired_stock_reservations();

  select * into existing_order
  from public.orders
  where user_id = auth.uid() and idempotency_key = p_idempotency_key;
  if existing_order.id is not null then
    return jsonb_build_object(
      'id', existing_order.id,
      'public_number', existing_order.public_number,
      'version', existing_order.version
    );
  end if;

  select * into selected_quote
  from public.checkout_quotes
  where id = p_quote_id and user_id = auth.uid()
  for update;
  if selected_quote.id is null
     or selected_quote.used_at is not null
     or selected_quote.expires_at <= now() then
    raise exception 'QUOTE_EXPIRED';
  end if;
  if selected_quote.conflicts <> '[]'::jsonb then
    raise exception 'CART_CONFLICT';
  end if;

  select * into current_cart
  from public.carts
  where id = selected_quote.cart_id
    and user_id = auth.uid()
    and status = 'active'
  for update;
  if current_cart.id is null or current_cart.version <> p_cart_version then
    raise exception 'CART_VERSION_CONFLICT:%', current_cart.version;
  end if;

  perform 1
  from public.product_variants variant
  join public.cart_items item on item.variant_id = variant.id
  where item.cart_id = current_cart.id
  order by variant.id
  for update of variant;

  select product.name into insufficient_product
  from public.cart_items item
  join public.product_variants variant on variant.id = item.variant_id
  join public.products product on product.id = variant.product_id
  where item.cart_id = current_cart.id
    and (
      not variant.is_active
      or product.status <> 'active'
      or item.quantity > variant.stock_available
      or item.price_seen_minor <> variant.price_minor
    )
  limit 1;
  if insufficient_product is not null then
    raise exception 'CART_CONFLICT:%', insufficient_product;
  end if;

  if p_fulfillment_type = 'delivery' then
    select jsonb_build_object(
      'id', id,
      'label', label,
      'formatted_address', formatted_address
    )
    into address_data
    from public.addresses
    where id = p_address_id and user_id = auth.uid();
    if address_data is null then raise exception 'ADDRESS_REQUIRED'; end if;
  end if;

  insert into public.orders (
    public_number, user_id, shop_id, status, fulfillment_type,
    address_snapshot, subtotal_minor, discount_minor, service_fee_minor,
    delivery_fee_minor, total_minor, reservation_expires_at, idempotency_key
  )
  values (
    'NX-' || upper(substr(encode(gen_random_bytes(5), 'hex'), 1, 6)),
    auth.uid(), current_cart.shop_id, 'awaiting_payment',
    p_fulfillment_type, address_data, selected_quote.subtotal_minor,
    selected_quote.discount_minor, selected_quote.service_fee_minor,
    selected_quote.delivery_fee_minor, selected_quote.total_minor,
    now() + interval '15 minutes', p_idempotency_key
  )
  returning * into created_order;

  insert into public.order_items (
    order_id, variant_id, product_name, variant_name, sku, quantity,
    unit_price_minor
  )
  select
    created_order.id, variant.id, product.name, variant.name, variant.sku,
    item.quantity, variant.price_minor
  from public.cart_items item
  join public.product_variants variant on variant.id = item.variant_id
  join public.products product on product.id = variant.product_id
  where item.cart_id = current_cart.id;

  insert into public.stock_reservations (
    order_id, variant_id, quantity, expires_at
  )
  select
    created_order.id, item.variant_id, item.quantity,
    created_order.reservation_expires_at
  from public.cart_items item
  where item.cart_id = current_cart.id;

  update public.product_variants variant
    set stock_available = variant.stock_available - item.quantity,
        updated_at = now()
    from public.cart_items item
    where item.cart_id = current_cart.id and item.variant_id = variant.id;

  insert into public.order_status_events (
    order_id, from_status, to_status, actor_id, actor_label
  )
  values (
    created_order.id, 'draft', 'awaiting_payment', auth.uid(), 'Client'
  );

  update public.checkout_quotes set used_at = now()
    where id = selected_quote.id;
  update public.carts
    set status = 'converted', updated_at = now()
    where id = current_cart.id;

  return jsonb_build_object(
    'id', created_order.id,
    'public_number', created_order.public_number,
    'version', created_order.version
  );
end;
$$;

create or replace function public.transition_order(
  p_order_id uuid,
  p_target_status text,
  p_expected_version bigint,
  p_reason text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_order public.orders;
  transition_allowed boolean := false;
  actor_name text;
begin
  select * into current_order
  from public.orders
  where id = p_order_id
    and (
      user_id = auth.uid()
      or public.is_shop_member(shop_id)
    )
  for update;

  if current_order.id is null then raise exception 'FORBIDDEN'; end if;
  if current_order.version <> p_expected_version then
    raise exception 'VERSION_CONFLICT:%', current_order.version;
  end if;

  transition_allowed := case
    when current_order.status = 'draft'
      and p_target_status in ('awaiting_payment', 'cancelled') then true
    when current_order.status = 'awaiting_payment'
      and p_target_status in ('confirmed', 'payment_failed', 'cancelled')
      then true
    when current_order.status = 'confirmed'
      and p_target_status in ('accepted', 'rejected', 'cancelled') then true
    when current_order.status = 'accepted'
      and p_target_status in ('preparing', 'cancelled') then true
    when current_order.status = 'preparing'
      and p_target_status in ('ready_for_pickup', 'cancelled') then true
    when current_order.status = 'ready_for_pickup'
      and p_target_status = 'picked_up' then true
    when current_order.status = 'picked_up'
      and p_target_status = 'delivering' then true
    when current_order.status = 'delivering'
      and p_target_status = 'delivered' then true
    when current_order.status in ('delivered', 'cancelled')
      and p_target_status = 'refunded' then true
    else false
  end;
  if not transition_allowed then raise exception 'INVALID_TRANSITION'; end if;

  if current_order.user_id = auth.uid()
     and p_target_status <> 'cancelled' then
    raise exception 'FORBIDDEN';
  end if;

  update public.orders
    set status = p_target_status,
        version = version + 1,
        updated_at = now()
    where id = current_order.id;

  actor_name := case
    when current_order.user_id = auth.uid() then 'Client'
    else 'Boutique'
  end;
  insert into public.order_status_events (
    order_id, from_status, to_status, actor_id, actor_label, reason
  )
  values (
    current_order.id, current_order.status, p_target_status, auth.uid(),
    actor_name, p_reason
  );

  if p_target_status in ('cancelled', 'rejected', 'payment_failed') then
    with released as (
      update public.stock_reservations
        set status = 'released', updated_at = now()
        where order_id = current_order.id and status = 'active'
        returning variant_id, quantity
    )
    update public.product_variants variant
      set stock_available = variant.stock_available + released.quantity,
          updated_at = now()
      from released
      where variant.id = released.variant_id;
  end if;
end;
$$;

revoke all on function public.release_expired_stock_reservations() from public;
revoke all on function public.sync_cart(uuid, bigint, jsonb) from public;
revoke all on function public.clear_cart() from public;
revoke all on function public.quote_checkout(bigint, text, uuid) from public;
revoke all on function public.create_order_from_cart(
  uuid, bigint, text, uuid, text
) from public;
revoke all on function public.transition_order(
  uuid, text, bigint, text
) from public;

grant execute on function public.sync_cart(uuid, bigint, jsonb)
  to authenticated;
grant execute on function public.clear_cart() to authenticated;
grant execute on function public.quote_checkout(bigint, text, uuid)
  to authenticated;
grant execute on function public.create_order_from_cart(
  uuid, bigint, text, uuid, text
) to authenticated;
grant execute on function public.transition_order(
  uuid, text, bigint, text
) to authenticated;
