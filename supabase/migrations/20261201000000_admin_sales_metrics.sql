begin;

do $$
begin
  if to_regprocedure('public.current_user_id()') is null then
    raise exception
      'Aplica primero la migración 20261127000000_firebase_auth_bridge.sql.';
  end if;
end;
$$;

create or replace function public.get_admin_sales_metrics()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.current_user_id();
  v_total_sales numeric(12, 2);
  v_average_ticket numeric(12, 2);
begin
  if v_user_id is null or not exists (
    select 1
    from public.user_profiles as profile
    where profile.id = v_user_id
      and profile.role = 'admin'
  ) then
    raise exception 'No tienes permiso para consultar las métricas.';
  end if;

  select
    coalesce(sum(order_row.total), 0),
    coalesce(avg(order_row.total), 0)
  into v_total_sales, v_average_ticket
  from public.orders as order_row
  where order_row.status = 'paid'
    and order_row.payment_status = 'approved';

  return jsonb_build_object(
    'total_sales', v_total_sales,
    'average_ticket', v_average_ticket
  );
end;
$$;

revoke all on function public.get_admin_sales_metrics()
from public, anon;
grant execute on function public.get_admin_sales_metrics()
to authenticated;

commit;
