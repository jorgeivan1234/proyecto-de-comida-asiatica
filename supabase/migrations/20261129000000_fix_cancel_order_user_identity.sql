begin;

do $$
declare
  v_identity_function regprocedure :=
    to_regprocedure('public.current_user_id()');
  v_cancel_function regprocedure :=
    to_regprocedure('public.cancel_my_order(bigint,text)');
  v_definition text;
begin
  if v_identity_function is null then
    raise exception
      'Aplica primero la migración del puente de identidad Firebase.';
  end if;

  if v_cancel_function is null then
    raise exception
      'No existe cancel_my_order(bigint,text); aplica la migración de cancelación.';
  end if;

  v_definition := pg_get_functiondef(v_cancel_function);
  if position('auth.uid()' in v_definition) > 0 then
    execute replace(
      v_definition,
      'auth.uid()',
      'public.current_user_id()'
    );
  end if;

  v_definition := pg_get_functiondef(v_cancel_function);
  if position('auth.uid()' in v_definition) > 0 then
    raise exception
      'cancel_my_order todavía depende de auth.uid(); no se aplicó la corrección.';
  end if;
end;
$$;

commit;
