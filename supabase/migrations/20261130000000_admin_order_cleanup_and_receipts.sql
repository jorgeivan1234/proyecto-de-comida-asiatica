begin;

do $$
begin
  if to_regprocedure('public.current_user_id()') is null then
    raise exception
      'Aplica primero la migración del puente de identidad Firebase.';
  end if;
end;
$$;

alter table public.orders
  add column if not exists driver_name text;

grant update (fulfillment_status, driver_name)
on public.orders to authenticated;

create or replace function public.expire_orders_admin()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.current_user_id();
  v_expired_count integer;
begin
  if v_user_id is null or not exists (
    select 1
    from public.user_profiles as profile
    where profile.id = v_user_id
      and profile.role = 'admin'
  ) then
    raise exception 'No tienes permiso para actualizar pedidos expirados.';
  end if;

  update public.orders
  set status = 'expired',
      payment_status = 'expired'
  where status = 'pending_payment'
    and reservation_expires_at <= now();

  get diagnostics v_expired_count = row_count;

  delete from public.order_stock_reservations
  where expires_at <= now()
     or order_id in (
       select id
       from public.orders
       where status = 'expired'
     );

  return v_expired_count;
end;
$$;

revoke all on function public.expire_orders_admin()
from public, anon;
grant execute on function public.expire_orders_admin()
to authenticated;

drop policy if exists orders_admin_update_fulfillment on public.orders;
create policy orders_admin_update_fulfillment
on public.orders
for update
to authenticated
using (
  status = 'paid'
  and payment_status = 'approved'
  and exists (
    select 1
    from public.user_profiles as profile
    where profile.id = public.current_user_id()
      and profile.role = 'admin'
  )
)
with check (
  status = 'paid'
  and payment_status = 'approved'
  and exists (
    select 1
    from public.user_profiles as profile
    where profile.id = public.current_user_id()
      and profile.role = 'admin'
  )
);

do $$
declare
  v_constraint record;
begin
  for v_constraint in
    select constraint_row.conname
    from pg_constraint as constraint_row
    where constraint_row.contype = 'f'
      and constraint_row.conrelid = 'public.wallet_transactions'::regclass
      and constraint_row.confrelid = 'public.orders'::regclass
  loop
    execute format(
      'alter table public.wallet_transactions drop constraint %I',
      v_constraint.conname
    );
  end loop;
end;
$$;

alter table public.wallet_transactions
  add constraint wallet_transactions_order_id_fkey
  foreign key (order_id)
  references public.orders(id)
  on delete set null;

create or replace function public.delete_order_admin(p_order_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.current_user_id();
begin
  if v_user_id is null or not exists (
    select 1
    from public.user_profiles as profile
    where profile.id = v_user_id
      and profile.role = 'admin'
  ) then
    raise exception 'No tienes permiso para eliminar pedidos.';
  end if;

  delete from public.orders
  where id = p_order_id
    and (
      status = 'expired'
      or (
        status = 'cancelled'
        and payment_status not in ('refund_pending', 'refund_requested')
      )
    );

  if not found then
    raise exception
      'Solo se pueden eliminar pedidos cancelados o expirados sin reembolsos pendientes.';
  end if;
end;
$$;

revoke all on function public.delete_order_admin(bigint)
from public, anon;
grant execute on function public.delete_order_admin(bigint)
to authenticated;

commit;
