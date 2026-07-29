create table if not exists public.shops (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) >= 2),
  slug text not null unique
    check (slug = lower(slug) and slug ~ '^[a-z0-9-]+$'),
  description text not null default '',
  image_url text,
  is_open boolean not null default false,
  currency char(3) not null default 'XAF' check (currency = 'XAF'),
  status text not null default 'draft'
    check (status in ('draft', 'active', 'suspended', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.shop_members (
  shop_id uuid not null references public.shops(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null check (role in ('owner', 'manager', 'catalog_editor')),
  created_at timestamptz not null default now(),
  primary key (shop_id, user_id)
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  name text not null check (char_length(trim(name)) >= 2),
  slug text not null check (slug = lower(slug) and slug ~ '^[a-z0-9-]+$'),
  position integer not null default 0 check (position >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (shop_id, slug),
  unique (id, shop_id)
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  category_id uuid,
  name text not null check (char_length(trim(name)) >= 2),
  slug text not null check (slug = lower(slug) and slug ~ '^[a-z0-9-]+$'),
  description text not null default '',
  image_url text,
  rating numeric(2,1) check (rating between 0 and 5),
  status text not null default 'draft'
    check (status in ('draft', 'active', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (shop_id, slug),
  constraint products_category_same_shop_fk
    foreign key (category_id, shop_id)
    references public.categories(id, shop_id)
);

create table if not exists public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  name text not null check (char_length(trim(name)) >= 1),
  sku text not null unique check (char_length(trim(sku)) >= 3),
  price_minor bigint not null check (price_minor >= 0),
  stock_available integer not null default 0 check (stock_available >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists shops_status_name_idx
  on public.shops(status, name);
create index if not exists categories_shop_position_idx
  on public.categories(shop_id, position, name);
create index if not exists products_shop_status_name_idx
  on public.products(shop_id, status, name);
create index if not exists products_category_status_idx
  on public.products(category_id, status);
create index if not exists product_variants_product_active_idx
  on public.product_variants(product_id, is_active);
create index if not exists shop_members_user_idx
  on public.shop_members(user_id);

alter table public.shops enable row level security;
alter table public.shop_members enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.product_variants enable row level security;

create or replace function public.is_shop_member(target_shop_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.shop_members
    where shop_id = target_shop_id
      and user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_shop_member(uuid) from public;
grant execute on function public.is_shop_member(uuid)
  to authenticated;

create policy "shops_public_read_active"
  on public.shops for select
  to anon, authenticated
  using (status = 'active');

create policy "shops_members_read_own"
  on public.shops for select
  to authenticated
  using (public.is_shop_member(id));

create policy "shops_members_update_own"
  on public.shops for update
  to authenticated
  using (public.is_shop_member(id))
  with check (public.is_shop_member(id));

create policy "shop_members_read_own_membership"
  on public.shop_members for select
  to authenticated
  using (user_id = (select auth.uid()) or public.is_shop_member(shop_id));

create policy "categories_public_read_active"
  on public.categories for select
  to anon, authenticated
  using (
    is_active
    and exists (
      select 1 from public.shops
      where shops.id = categories.shop_id and shops.status = 'active'
    )
  );

create policy "categories_members_manage"
  on public.categories for all
  to authenticated
  using (public.is_shop_member(shop_id))
  with check (public.is_shop_member(shop_id));

create policy "products_public_read_active"
  on public.products for select
  to anon, authenticated
  using (
    status = 'active'
    and exists (
      select 1 from public.shops
      where shops.id = products.shop_id and shops.status = 'active'
    )
  );

create policy "products_members_manage"
  on public.products for all
  to authenticated
  using (public.is_shop_member(shop_id))
  with check (public.is_shop_member(shop_id));

create policy "variants_public_read_active_product"
  on public.product_variants for select
  to anon, authenticated
  using (
    is_active
    and exists (
      select 1
      from public.products
      join public.shops on shops.id = products.shop_id
      where products.id = product_variants.product_id
        and products.status = 'active'
        and shops.status = 'active'
    )
  );

create policy "variants_members_manage"
  on public.product_variants for all
  to authenticated
  using (
    exists (
      select 1 from public.products
      where products.id = product_variants.product_id
        and public.is_shop_member(products.shop_id)
    )
  )
  with check (
    exists (
      select 1 from public.products
      where products.id = product_variants.product_id
        and public.is_shop_member(products.shop_id)
    )
  );
