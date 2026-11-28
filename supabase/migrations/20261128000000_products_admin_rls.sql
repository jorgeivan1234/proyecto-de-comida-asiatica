begin;

do $$
begin
  if to_regprocedure('public.current_user_id()') is null then
    raise exception
      'Aplica primero la migración 20261127000000_firebase_auth_bridge.sql.';
  end if;
end;
$$;

alter table public.products enable row level security;

revoke all on table public.products from public, anon, authenticated;
grant select, insert, update, delete on table public.products to authenticated;

do $$
declare
  v_policy record;
begin
  for v_policy in
    select policyname
    from pg_policies
    where schemaname = 'public'
      and tablename = 'products'
      and cmd <> 'SELECT'
  loop
    execute format('drop policy %I on public.products', v_policy.policyname);
  end loop;
end;
$$;

drop policy if exists products_admin_select on public.products;
create policy products_admin_select
on public.products
for select
to authenticated
using (
  exists (
    select 1
    from public.user_profiles as profile
    where profile.id = public.current_user_id()
      and profile.role = 'admin'
  )
);

drop policy if exists products_admin_insert on public.products;
create policy products_admin_insert
on public.products
for insert
to authenticated
with check (
  exists (
    select 1
    from public.user_profiles as profile
    where profile.id = public.current_user_id()
      and profile.role = 'admin'
  )
);

drop policy if exists products_admin_update on public.products;
create policy products_admin_update
on public.products
for update
to authenticated
using (
  exists (
    select 1
    from public.user_profiles as profile
    where profile.id = public.current_user_id()
      and profile.role = 'admin'
  )
)
with check (
  exists (
    select 1
    from public.user_profiles as profile
    where profile.id = public.current_user_id()
      and profile.role = 'admin'
  )
);

drop policy if exists products_admin_delete on public.products;
create policy products_admin_delete
on public.products
for delete
to authenticated
using (
  exists (
    select 1
    from public.user_profiles as profile
    where profile.id = public.current_user_id()
      and profile.role = 'admin'
  )
);

do $$
declare
  v_sequence text;
begin
  v_sequence := pg_get_serial_sequence('public.products', 'id');
  if v_sequence is not null then
    execute format(
      'grant usage, select on sequence %s to authenticated',
      v_sequence
    );
  end if;
end;
$$;

commit;
