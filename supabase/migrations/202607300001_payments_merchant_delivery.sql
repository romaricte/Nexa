-- Sprint 7: paiement simulé, traitement commerçant et stock.
-- Sprint 8: profil livreur, offres, mission, position et PIN.

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  provider text not null default 'simulated'
    check (provider = 'simulated'),
  status text not null default 'pending'
    check (status in ('pending', 'captured', 'refused', 'expired')),
  amount_minor bigint not null check (amount_minor >= 0),
  idempotency_key text not null,
  failure_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (order_id, idempotency_key)
);

create index if not exists payments_order_created_idx
  on public.payments(order_id, created_at desc);

create table if not exists public.courier_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  validation_status text not null default 'pending'
    check (validation_status in ('pending', 'validated', 'suspended')),
  is_available boolean not null default false,
  battery_level integer not null default 100
    check (battery_level between 0 and 100),
  network_status text not null default 'offline'
    check (network_status in ('online', 'offline')),
  max_active_jobs integer not null default 1
    check (max_active_jobs between 1 and 3),
  updated_at timestamptz not null default now()
);

create table if not exists public.delivery_offers (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  courier_id uuid not null
    references public.courier_profiles(user_id) on delete cascade,
  status text not null default 'available'
    check (status in ('available', 'accepted', 'declined', 'expired')),
  distance_km numeric(7,2) not null check (distance_km >= 0),
  reward_minor bigint not null check (reward_minor >= 0),
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (order_id, courier_id)
);

create index if not exists delivery_offers_courier_status_expiry_idx
  on public.delivery_offers(courier_id, status, expires_at);

create table if not exists public.delivery_jobs (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique
    references public.orders(id) on delete cascade,
  offer_id uuid not null unique
    references public.delivery_offers(id) on delete restrict,
  courier_id uuid not null
    references public.courier_profiles(user_id) on delete restrict,
  status text not null default 'assigned'
    check (
      status in (
        'assigned', 'at_pickup', 'picked_up', 'delivering', 'delivered',
        'cancelled'
      )
    ),
  pickup_code_hash text not null,
  delivery_pin_hash text not null,
  picked_up_at timestamptz,
  delivered_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists delivery_jobs_courier_status_idx
  on public.delivery_jobs(courier_id, status);

create table if not exists public.courier_locations (
  id bigint generated always as identity primary key,
  courier_id uuid not null
    references public.courier_profiles(user_id) on delete cascade,
  job_id uuid not null references public.delivery_jobs(id) on delete cascade,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  accuracy_m double precision check (accuracy_m >= 0),
  battery_level integer check (battery_level between 0 and 100),
  recorded_at timestamptz not null default now()
);

create index if not exists courier_locations_job_recorded_idx
  on public.courier_locations(job_id, recorded_at desc);

alter table public.payments enable row level security;
alter table public.courier_profiles enable row level security;
alter table public.delivery_offers enable row level security;
alter table public.delivery_jobs enable row level security;
alter table public.courier_locations enable row level security;

create or replace function public.is_delivery_participant(target_job_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.delivery_jobs job
    join public.orders customer_order on customer_order.id = job.order_id
    where job.id = target_job_id
      and (
        job.courier_id = (select auth.uid())
        or customer_order.user_id = (select auth.uid())
        or public.is_shop_member(customer_order.shop_id)
      )
  );
$$;

revoke all on function public.is_delivery_participant(uuid) from public;
grant execute on function public.is_delivery_participant(uuid)
  to authenticated;

create policy "payments_participant_read"
  on public.payments for select
  to authenticated
  using (
    exists (
      select 1
      from public.orders
      where orders.id = payments.order_id
        and (
          orders.user_id = (select auth.uid())
          or public.is_shop_member(orders.shop_id)
        )
    )
  );

create policy "courier_profile_own"
  on public.courier_profiles for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "courier_profile_update_own"
  on public.courier_profiles for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "delivery_offers_courier_read"
  on public.delivery_offers for select
  to authenticated
  using (courier_id = (select auth.uid()));

create policy "orders_courier_offer_read"
  on public.orders for select
  to authenticated
  using (
    exists (
      select 1
      from public.delivery_offers
      where delivery_offers.order_id = orders.id
        and delivery_offers.courier_id = (select auth.uid())
    )
  );

create policy "delivery_jobs_participant_read"
  on public.delivery_jobs for select
  to authenticated
  using (public.is_delivery_participant(id));

create policy "courier_locations_participant_read"
  on public.courier_locations for select
  to authenticated
  using (public.is_delivery_participant(job_id));

create policy "courier_locations_courier_insert"
  on public.courier_locations for insert
  to authenticated
  with check (
    courier_id = (select auth.uid())
    and exists (
      select 1
      from public.delivery_jobs
      where delivery_jobs.id = courier_locations.job_id
        and delivery_jobs.courier_id = (select auth.uid())
        and delivery_jobs.status in ('assigned', 'at_pickup', 'picked_up', 'delivering')
    )
  );

create or replace function public.simulate_payment(
  p_order_id uuid,
  p_scenario text,
  p_idempotency_key text
)
returns public.payments
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_order public.orders;
  existing_payment public.payments;
  created_payment public.payments;
  target_payment_status text;
  target_order_status text;
  failure_message text;
begin
  if p_scenario not in ('success', 'refused', 'expired') then
    raise exception 'INVALID_PAYMENT_SCENARIO';
  end if;

  select * into current_order
  from public.orders
  where id = p_order_id and user_id = auth.uid()
  for update;

  if current_order.id is null then raise exception 'FORBIDDEN'; end if;

  select * into existing_payment
  from public.payments
  where order_id = p_order_id
    and idempotency_key = p_idempotency_key;
  if existing_payment.id is not null then return existing_payment; end if;

  if current_order.status <> 'awaiting_payment' then
    raise exception 'INVALID_PAYMENT_STATE';
  end if;

  if current_order.reservation_expires_at <= now() then
    p_scenario := 'expired';
  end if;

  target_payment_status := case p_scenario
    when 'success' then 'captured'
    when 'refused' then 'refused'
    else 'expired'
  end;
  target_order_status := case
    when p_scenario = 'success' then 'confirmed'
    else 'payment_failed'
  end;
  failure_message := case p_scenario
    when 'refused' then 'Paiement simulé refusé'
    when 'expired' then 'Délai de paiement expiré'
    else null
  end;

  insert into public.payments (
    order_id, status, amount_minor, idempotency_key, failure_reason
  )
  values (
    current_order.id, target_payment_status, current_order.total_minor,
    p_idempotency_key, failure_message
  )
  returning * into created_payment;

  update public.orders
    set status = target_order_status,
        version = version + 1,
        updated_at = now()
    where id = current_order.id;

  insert into public.order_status_events (
    order_id, from_status, to_status, actor_id, actor_label, reason
  )
  values (
    current_order.id, current_order.status, target_order_status, auth.uid(),
    'Paiement simulé', failure_message
  );

  if target_order_status = 'confirmed' then
    update public.stock_reservations
      set status = 'captured', updated_at = now()
      where order_id = current_order.id and status = 'active';
  else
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

  return created_payment;
end;
$$;

create or replace function public.adjust_stock(
  p_shop_id uuid,
  p_variant_id uuid,
  p_stock_on_hand integer
)
returns public.product_variants
language plpgsql
security definer
set search_path = ''
as $$
declare
  reserved_quantity integer;
  updated_variant public.product_variants;
begin
  if not public.is_shop_member(p_shop_id) then raise exception 'FORBIDDEN'; end if;
  if p_stock_on_hand < 0 then raise exception 'INVALID_STOCK'; end if;
  if not exists (
    select 1
    from public.product_variants variant
    join public.products product on product.id = variant.product_id
    where variant.id = p_variant_id and product.shop_id = p_shop_id
  ) then
    raise exception 'VARIANT_NOT_FOUND';
  end if;

  select coalesce(sum(reservation.quantity), 0)::integer
    into reserved_quantity
  from public.stock_reservations reservation
  where reservation.variant_id = p_variant_id
    and reservation.status = 'active'
    and reservation.expires_at > now();

  if p_stock_on_hand < reserved_quantity then
    raise exception 'STOCK_BELOW_RESERVED:%', reserved_quantity;
  end if;

  update public.product_variants
    set stock_available = p_stock_on_hand - reserved_quantity,
        updated_at = now()
    where id = p_variant_id
    returning * into updated_variant;
  return updated_variant;
end;
$$;

create or replace function public.accept_delivery_offer(p_offer_id uuid)
returns public.delivery_jobs
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_offer public.delivery_offers;
  profile public.courier_profiles;
  created_job public.delivery_jobs;
begin
  select * into profile
  from public.courier_profiles
  where user_id = auth.uid()
  for update;
  if profile.validation_status <> 'validated'
     or not profile.is_available
     or profile.network_status <> 'online'
     or profile.battery_level <= 10 then
    raise exception 'COURIER_UNAVAILABLE';
  end if;

  if (
    select count(*)
    from public.delivery_jobs
    where courier_id = auth.uid()
      and status not in ('delivered', 'cancelled')
  ) >= profile.max_active_jobs then
    raise exception 'ACTIVE_JOB_LIMIT';
  end if;

  select * into current_offer
  from public.delivery_offers
  where id = p_offer_id and courier_id = auth.uid()
  for update;
  if current_offer.id is null then raise exception 'OFFER_NOT_FOUND'; end if;
  if current_offer.status <> 'available'
     or current_offer.expires_at <= now() then
    update public.delivery_offers
      set status = 'expired', updated_at = now()
      where id = p_offer_id and status = 'available';
    raise exception 'OFFER_EXPIRED';
  end if;

  update public.delivery_offers
    set status = 'accepted', updated_at = now()
    where id = current_offer.id;

  insert into public.delivery_jobs (
    order_id, offer_id, courier_id, pickup_code_hash, delivery_pin_hash
  )
  values (
    current_offer.order_id,
    current_offer.id,
    auth.uid(),
    crypt('2468', gen_salt('bf')),
    crypt('1357', gen_salt('bf'))
  )
  returning * into created_job;
  return created_job;
end;
$$;

create or replace function public.expire_delivery_offers()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  expired_count integer;
begin
  update public.delivery_offers
    set status = 'expired', updated_at = now()
    where courier_id = auth.uid()
      and status = 'available'
      and expires_at <= now();
  get diagnostics expired_count = row_count;
  return expired_count;
end;
$$;

create or replace function public.update_courier_state(
  p_is_available boolean,
  p_battery_level integer,
  p_network_status text
)
returns public.courier_profiles
language plpgsql
security definer
set search_path = ''
as $$
declare
  updated_profile public.courier_profiles;
begin
  if p_battery_level not between 0 and 100 then
    raise exception 'INVALID_BATTERY_LEVEL';
  end if;
  if p_network_status not in ('online', 'offline') then
    raise exception 'INVALID_NETWORK_STATUS';
  end if;
  if p_is_available and p_battery_level <= 10 then
    raise exception 'BATTERY_TOO_LOW';
  end if;

  update public.courier_profiles
    set is_available = p_is_available,
        battery_level = p_battery_level,
        network_status = p_network_status,
        updated_at = now()
    where user_id = auth.uid()
    returning * into updated_profile;
  if updated_profile.user_id is null then
    raise exception 'COURIER_PROFILE_NOT_FOUND';
  end if;
  return updated_profile;
end;
$$;

create or replace function public.advance_delivery_job(
  p_job_id uuid,
  p_action text,
  p_code text default null
)
returns public.delivery_jobs
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_job public.delivery_jobs;
  current_order public.orders;
  courier public.courier_profiles;
  next_job_status text;
  next_order_status text;
  event_reason text;
  updated_job public.delivery_jobs;
begin
  select * into current_job
  from public.delivery_jobs
  where id = p_job_id and courier_id = auth.uid()
  for update;
  if current_job.id is null then raise exception 'JOB_NOT_FOUND'; end if;

  select * into courier
  from public.courier_profiles
  where user_id = auth.uid();

  next_job_status := case
    when current_job.status = 'assigned'
      and p_action = 'arrive_at_pickup' then 'at_pickup'
    when current_job.status = 'at_pickup'
      and p_action = 'confirm_pickup' then 'picked_up'
    when current_job.status = 'picked_up'
      and p_action = 'start_delivery' then 'delivering'
    when current_job.status = 'delivering'
      and p_action = 'confirm_delivery' then 'delivered'
    else null
  end;
  if next_job_status is null then raise exception 'INVALID_JOB_TRANSITION'; end if;

  if p_action = 'confirm_pickup'
     and (
       p_code is null
       or crypt(p_code, current_job.pickup_code_hash)
          <> current_job.pickup_code_hash
     ) then
    raise exception 'INVALID_PICKUP_CODE';
  end if;
  if p_action = 'confirm_delivery' then
    if courier.network_status <> 'online' then
      raise exception 'NETWORK_REQUIRED';
    end if;
    if p_code is null
       or crypt(p_code, current_job.delivery_pin_hash)
          <> current_job.delivery_pin_hash then
      raise exception 'INVALID_DELIVERY_PIN';
    end if;
  end if;

  next_order_status := case p_action
    when 'confirm_pickup' then 'picked_up'
    when 'start_delivery' then 'delivering'
    when 'confirm_delivery' then 'delivered'
    else null
  end;
  event_reason := case p_action
    when 'confirm_pickup' then 'Récupération validée par code'
    when 'confirm_delivery' then 'PIN client validé'
    else null
  end;

  if next_order_status is not null then
    select * into current_order
    from public.orders
    where id = current_job.order_id
    for update;
    if (
      next_order_status = 'picked_up'
      and current_order.status <> 'ready_for_pickup'
    ) or (
      next_order_status = 'delivering'
      and current_order.status <> 'picked_up'
    ) or (
      next_order_status = 'delivered'
      and current_order.status <> 'delivering'
    ) then
      raise exception 'INVALID_ORDER_TRANSITION';
    end if;

    update public.orders
      set status = next_order_status,
          version = version + 1,
          updated_at = now()
      where id = current_order.id;
    insert into public.order_status_events (
      order_id, from_status, to_status, actor_id, actor_label, reason
    )
    values (
      current_order.id, current_order.status, next_order_status, auth.uid(),
      'Livreur', event_reason
    );
  end if;

  update public.delivery_jobs
    set status = next_job_status,
        picked_up_at = case
          when next_job_status = 'picked_up' then now()
          else picked_up_at
        end,
        delivered_at = case
          when next_job_status = 'delivered' then now()
          else delivered_at
        end,
        updated_at = now()
    where id = current_job.id
    returning * into updated_job;
  return updated_job;
end;
$$;

revoke all on function public.simulate_payment(uuid, text, text) from public;
revoke all on function public.adjust_stock(uuid, uuid, integer) from public;
revoke all on function public.accept_delivery_offer(uuid) from public;
revoke all on function public.expire_delivery_offers() from public;
revoke all on function public.update_courier_state(boolean, integer, text)
  from public;
revoke all on function public.advance_delivery_job(uuid, text, text)
  from public;

grant execute on function public.simulate_payment(uuid, text, text)
  to authenticated;
grant execute on function public.adjust_stock(uuid, uuid, integer)
  to authenticated;
grant execute on function public.accept_delivery_offer(uuid)
  to authenticated;
grant execute on function public.expire_delivery_offers()
  to authenticated;
grant execute on function public.update_courier_state(boolean, integer, text)
  to authenticated;
grant execute on function public.advance_delivery_job(uuid, text, text)
  to authenticated;

create or replace function public.dispatch_ready_delivery_order()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'ready_for_pickup'
     and new.fulfillment_type = 'delivery'
     and old.status is distinct from new.status then
    insert into public.delivery_offers (
      order_id, courier_id, distance_km, reward_minor, expires_at
    )
    select
      new.id,
      courier.user_id,
      4.2,
      greatest(new.delivery_fee_minor, 1000),
      now() + interval '2 minutes'
    from public.courier_profiles courier
    where courier.validation_status = 'validated'
      and courier.is_available
      and courier.network_status = 'online'
      and courier.battery_level > 10
    on conflict (order_id, courier_id) do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists dispatch_ready_delivery_order
  on public.orders;
create trigger dispatch_ready_delivery_order
  after update of status on public.orders
  for each row execute function public.dispatch_ready_delivery_order();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'orders'
  ) then
    alter publication supabase_realtime add table public.orders;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'delivery_offers'
  ) then
    alter publication supabase_realtime add table public.delivery_offers;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'delivery_jobs'
  ) then
    alter publication supabase_realtime add table public.delivery_jobs;
  end if;
end
$$;
