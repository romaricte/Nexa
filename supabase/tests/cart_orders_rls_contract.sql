begin;

select plan(16);

select has_table('public', 'carts', 'carts exists');
select has_table('public', 'cart_items', 'cart_items exists');
select has_table('public', 'checkout_quotes', 'checkout quotes exist');
select has_table('public', 'orders', 'orders exists');
select has_table('public', 'order_items', 'order items exist');
select has_table(
  'public',
  'order_status_events',
  'order status events exist'
);
select has_table(
  'public',
  'stock_reservations',
  'stock reservations exist'
);

select col_type_is(
  'public',
  'orders',
  'total_minor',
  'bigint',
  'order totals use integer minor units'
);

select policies_are(
  'public',
  'carts',
  array['carts_owner_all'],
  'cart is private to its owner'
);

select policies_are(
  'public',
  'orders',
  array['orders_courier_offer_read', 'orders_participant_read'],
  'orders are readable only by participants'
);

select has_function(
  'public',
  'sync_cart',
  array['uuid', 'bigint', 'jsonb'],
  'atomic cart synchronization exists'
);
select has_function(
  'public',
  'quote_checkout',
  array['bigint', 'text', 'uuid'],
  'server checkout quote exists'
);
select has_function(
  'public',
  'create_order_from_cart',
  array['uuid', 'bigint', 'text', 'uuid', 'text'],
  'idempotent order creation exists'
);
select has_function(
  'public',
  'transition_order',
  array['uuid', 'text', 'bigint', 'text'],
  'versioned order transition exists'
);
select has_function(
  'public',
  'release_expired_stock_reservations',
  array[]::text[],
  'expired reservations can be released'
);

select has_index(
  'public',
  'orders',
  'orders_user_created_idx',
  'order history is indexed'
);

select * from finish();
rollback;
