do $$
declare
  profile_policy_count integer;
  address_policy_count integer;
  avatar_policy_count integer;
begin
  if not exists (
    select 1
    from pg_class
    where oid = 'public.profiles'::regclass
      and relrowsecurity
  ) then
    raise exception 'RLS must be enabled on public.profiles';
  end if;

  if not exists (
    select 1
    from pg_class
    where oid = 'public.addresses'::regclass
      and relrowsecurity
  ) then
    raise exception 'RLS must be enabled on public.addresses';
  end if;

  select count(*)
  into profile_policy_count
  from pg_policies
  where schemaname = 'public'
    and tablename = 'profiles'
    and policyname in (
      'profiles_select_own',
      'profiles_insert_own',
      'profiles_update_own'
    );

  if profile_policy_count <> 3 then
    raise exception
      'Expected 3 profile policies, found %',
      profile_policy_count;
  end if;

  select count(*)
  into address_policy_count
  from pg_policies
  where schemaname = 'public'
    and tablename = 'addresses'
    and policyname in (
      'addresses_select_own',
      'addresses_insert_own',
      'addresses_update_own',
      'addresses_delete_own'
    );

  if address_policy_count <> 4 then
    raise exception
      'Expected 4 address policies, found %',
      address_policy_count;
  end if;

  select count(*)
  into avatar_policy_count
  from pg_policies
  where schemaname = 'storage'
    and tablename = 'objects'
    and policyname in (
      'avatars_insert_own_folder',
      'avatars_update_own_folder',
      'avatars_delete_own_folder'
    );

  if avatar_policy_count <> 3 then
    raise exception
      'Expected 3 avatar policies, found %',
      avatar_policy_count;
  end if;

  if to_regprocedure(
    'public.create_user_address(text,text,boolean)'
  ) is null then
    raise exception 'create_user_address function is missing';
  end if;
end;
$$;
