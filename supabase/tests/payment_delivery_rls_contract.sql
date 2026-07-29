begin;

select plan(18);

select has_table('public', 'payments', 'payments exist');
select has_table('public', 'courier_profiles', 'courier profiles exist');
select has_table('public', 'delivery_offers', 'delivery offers exist');
select has_table('public', 'delivery_jobs', 'delivery jobs exist');
select has_table('public', 'courier_locations', 'courier locations exist');

select col_type_is(
  'public',
  'payments',
  'amount_minor',
  'bigint',
  'payment amounts use integer minor units'
);

select policies_are(
  'public',
  'payments',
  array['payments_participant_read'],
  'payments are read-only for order participants'
);
select policies_are(
  'public',
  'delivery_offers',
  array['delivery_offers_courier_read'],
  'offers are private to the selected courier'
);
select policies_are(
  'public',
  'delivery_jobs',
  array['delivery_jobs_participant_read'],
  'jobs are readable only by delivery participants'
);
select policies_are(
  'public',
  'courier_locations',
  array[
    'courier_locations_courier_insert',
    'courier_locations_participant_read'
  ],
  'locations are inserted by courier and read by participants'
);

select has_function(
  'public',
  'simulate_payment',
  array['uuid', 'text', 'text'],
  'idempotent simulated payment exists'
);
select has_function(
  'public',
  'adjust_stock',
  array['uuid', 'uuid', 'integer'],
  'reserved-aware stock adjustment exists'
);
select has_function(
  'public',
  'accept_delivery_offer',
  array['uuid'],
  'atomic offer acceptance exists'
);
select has_function(
  'public',
  'update_courier_state',
  array['boolean', 'integer', 'text'],
  'courier device state update exists'
);
select has_function(
  'public',
  'advance_delivery_job',
  array['uuid', 'text', 'text'],
  'coded delivery transitions exist'
);
select has_function(
  'public',
  'expire_delivery_offers',
  array[]::text[],
  'expired offers can be released'
);

select has_index(
  'public',
  'delivery_offers',
  'delivery_offers_courier_status_expiry_idx',
  'courier offer queue is indexed'
);
select has_index(
  'public',
  'courier_locations',
  'courier_locations_job_recorded_idx',
  'latest job locations are indexed'
);

select * from finish();
rollback;
