-- Códigos de vinculación: caducidad por defecto 30 minutos (antes 24 h).
-- Siguen siendo de un solo uso (consumed_at al canjear).

drop function if exists public.create_my_link_code(int);

create or replace function public.create_my_link_code(p_minutes int default 30)
returns table (code text, expires_at timestamptz)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_code text;
  v_expires timestamptz;
  attempts int := 0;
begin
  if auth.uid() is null then
    raise exception 'Usuario no autenticado';
  end if;

  if not exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'persona'
  ) then
    raise exception 'Solo las personas pueden crear un código de vinculación';
  end if;

  -- Entre 5 minutos y 2 horas.
  if p_minutes is null or p_minutes < 5 or p_minutes > 120 then
    raise exception 'Validez del código no válida';
  end if;

  -- Invalida códigos activos previos (solo uno vigente; un solo uso).
  update public.link_codes
  set consumed_at = now()
  where patient_id = auth.uid()
    and consumed_at is null;

  v_expires := now() + make_interval(mins => p_minutes);

  loop
    attempts := attempts + 1;
    v_code := public._generate_link_code();
    begin
      insert into public.link_codes (patient_id, code, expires_at)
      values (auth.uid(), v_code, v_expires);
      exit;
    exception
      when unique_violation then
        if attempts >= 10 then
          raise exception 'No se pudo generar un código único';
        end if;
    end;
  end loop;

  return query select v_code, v_expires;
end;
$$;

revoke all on function public.create_my_link_code(int) from public;
grant execute on function public.create_my_link_code(int) to authenticated;

-- Endurece canje: rechazo explícito si ya fue usado.
create or replace function public.redeem_link_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  normalized text;
  link_row public.link_codes%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Usuario no autenticado';
  end if;

  if not public.current_user_is_caregiver() then
    raise exception 'Solo cuidadores pueden canjear un código';
  end if;

  normalized := upper(trim(p_code));
  normalized := replace(normalized, '-', '');
  normalized := replace(normalized, ' ', '');

  if normalized is null or length(normalized) <> 8 then
    raise exception 'Código no válido';
  end if;

  select * into link_row
  from public.link_codes
  where code = normalized
  for update;

  if not found then
    raise exception 'Código no válido o caducado';
  end if;

  if link_row.consumed_at is not null then
    raise exception 'Este código ya fue utilizado';
  end if;

  if link_row.expires_at <= now() then
    raise exception 'Código no válido o caducado';
  end if;

  if link_row.patient_id = auth.uid() then
    raise exception 'No puedes vincularte contigo mismo';
  end if;

  if not public.profile_is_persona(link_row.patient_id) then
    raise exception 'Código no válido';
  end if;

  begin
    insert into public.patient_caregiver_links (patient_id, caregiver_id)
    values (link_row.patient_id, auth.uid());
  exception
    when unique_violation then
      update public.link_codes
      set consumed_at = now()
      where id = link_row.id;
      raise exception 'Esta persona ya está vinculada';
  end;

  update public.link_codes
  set consumed_at = now()
  where id = link_row.id
    and consumed_at is null;

  if not found then
    raise exception 'Este código ya fue utilizado';
  end if;

  return link_row.patient_id;
end;
$$;

revoke all on function public.redeem_link_code(text) from public;
grant execute on function public.redeem_link_code(text) to authenticated;
