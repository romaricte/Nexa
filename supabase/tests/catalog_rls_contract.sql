begin;

select plan(8);

select has_table('public', 'shops', 'shops exists');
select has_table('public', 'categories', 'categories exists');
select has_table('public', 'products', 'products exists');
select has_table('public', 'product_variants', 'product_variants exists');

select col_type_is(
  'public',
  'product_variants',
  'price_minor',
  'bigint',
  'prices are stored as integer minor units'
);

select policies_are(
  'public',
  'shops',
  array[
    'shops_members_read_own',
    'shops_members_update_own',
    'shops_public_read_active'
  ],
  'shops exposes active rows and member administration'
);

select policies_are(
  'public',
  'products',
  array[
    'products_members_manage',
    'products_public_read_active'
  ],
  'products separates public reading from member management'
);

select has_function(
  'public',
  'is_shop_member',
  array['uuid'],
  'membership helper exists'
);

select * from finish();
rollback;
