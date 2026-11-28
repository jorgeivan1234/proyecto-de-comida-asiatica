begin;

alter table public.user_profiles
  add column if not exists firebase_uid text;

create unique index if not exists user_profiles_firebase_uid_key
on public.user_profiles(firebase_uid)
where firebase_uid is not null;

do $$
declare
  v_constraint record;
begin
  for v_constraint in
    select
      constraint_row.conrelid::regclass as table_name,
      constraint_row.conname as constraint_name
    from pg_constraint as constraint_row
    where constraint_row.contype = 'f'
      and constraint_row.confrelid = 'auth.users'::regclass
      and constraint_row.conrelid in (
        'public.user_profiles'::regclass,
        'public.orders'::regclass,
        'public.customer_wallets'::regclass,
        'public.wallet_transactions'::regclass
      )
  loop
    execute format(
      'alter table %s drop constraint %I',
      v_constraint.table_name,
      v_constraint.constraint_name
    );
  end loop;
end;
$$;

create or replace function public.current_user_id()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_claims jsonb := auth.jwt();
  v_subject text := v_claims ->> 'sub';
  v_user_id uuid;
begin
  if v_claims ->> 'role' is distinct from 'authenticated' then
    return null;
  end if;

  if v_claims ->> 'iss' = 'https://securetoken.google.com/comida-asiatica-2026'
     and v_claims ->> 'aud' = 'comida-asiatica-2026' then
    select profile.id
    into v_user_id
    from public.user_profiles as profile
    where profile.firebase_uid = v_subject;

    return v_user_id;
  end if;

  if v_claims ->> 'iss' =
    'https://xyzrxlaccdtrbqkmutpf.supabase.co/auth/v1'
     and v_subject ~*
       '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return v_subject::uuid;
  end if;

  return null;
end;
$$;

revoke all on function public.current_user_id()
from public, anon;
grant execute on function public.current_user_id()
to authenticated;

create or replace function public.ensure_firebase_user_profile(
  p_full_name text default null,
  p_phone text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_claims jsonb := auth.jwt();
  v_firebase_uid text := v_claims ->> 'sub';
  v_profile_id uuid;
  v_role text;
begin
  if v_claims ->> 'iss' is distinct from
       'https://securetoken.google.com/comida-asiatica-2026'
     or v_claims ->> 'aud' is distinct from 'comida-asiatica-2026'
     or v_claims ->> 'role' is distinct from 'authenticated'
     or nullif(v_firebase_uid, '') is null then
    raise exception 'La sesión de Firebase no es válida.';
  end if;

  insert into public.user_profiles (
    id,
    firebase_uid,
    full_name,
    phone,
    role
  )
  values (
    gen_random_uuid(),
    v_firebase_uid,
    nullif(trim(p_full_name), ''),
    nullif(trim(p_phone), ''),
    'client'
  )
  on conflict (firebase_uid) where firebase_uid is not null
  do update set
    full_name = coalesce(
      nullif(trim(p_full_name), ''),
      public.user_profiles.full_name
    ),
    phone = coalesce(
      nullif(trim(p_phone), ''),
      public.user_profiles.phone
    )
  returning id, role into v_profile_id, v_role;

  return jsonb_build_object(
    'id', v_profile_id,
    'role', v_role
  );
end;
$$;

revoke all on function public.ensure_firebase_user_profile(text, text)
from public, anon;
grant execute on function public.ensure_firebase_user_profile(text, text)
to authenticated;

do $$
declare
  v_function record;
  v_definition text;
  v_policy record;
begin
  for v_function in
    select routine.oid
    from pg_proc as routine
    join pg_namespace as namespace
      on namespace.oid = routine.pronamespace
    where namespace.nspname = 'public'
      and routine.prosrc like '%auth.uid()%'
  loop
    v_definition := pg_get_functiondef(v_function.oid);
    execute replace(
      v_definition,
      'auth.uid()',
      'public.current_user_id()'
    );
  end loop;

  for v_policy in
    select *
    from pg_policies
    where schemaname = 'public'
      and (
        coalesce(qual, '') like '%auth.uid()%'
        or coalesce(with_check, '') like '%auth.uid()%'
      )
  loop
    if v_policy.qual is not null then
      execute format(
        'alter policy %I on %I.%I using (%s)',
        v_policy.policyname,
        v_policy.schemaname,
        v_policy.tablename,
        replace(v_policy.qual, 'auth.uid()', 'public.current_user_id()')
      );
    end if;

    if v_policy.with_check is not null then
      execute format(
        'alter policy %I on %I.%I with check (%s)',
        v_policy.policyname,
        v_policy.schemaname,
        v_policy.tablename,
        replace(
          v_policy.with_check,
          'auth.uid()',
          'public.current_user_id()'
        )
      );
    end if;
  end loop;
end;
$$;

commit;
