-- Gestión de vínculos: máx. 3 cuidadores, paciente puede revocar,
-- paciente ve perfiles de cuidadores vinculados.

-- ---------------------------------------------------------------------------
-- Visibilidad y borrado de vínculos
-- ---------------------------------------------------------------------------
drop policy if exists "Paciente elimina sus vínculos" on public.patient_caregiver_links;
create policy "Paciente elimina sus vínculos"
  on public.patient_caregiver_links for delete
  using (auth.uid() = patient_id);

drop policy if exists "Pacientes ven cuidadores vinculados" on public.profiles;
create policy "Pacientes ven cuidadores vinculados"
  on public.profiles for select
  using (
    exists (
      select 1
      from public.patient_caregiver_links l
      where l.caregiver_id = profiles.id
        and l.patient_id = auth.uid()
    )
  );

-- ---------------------------------------------------------------------------
-- Límite: máximo 3 cuidadores por persona
-- ---------------------------------------------------------------------------
create or replace function public.enforce_max_caregivers_per_patient()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  link_count int;
begin
  select count(*) into link_count
  from public.patient_caregiver_links
  where patient_id = new.patient_id;

  if link_count >= 3 then
    raise exception 'Esta persona ya tiene el máximo de 3 cuidadores vinculados';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_max_caregivers_per_patient on public.patient_caregiver_links;
create trigger trg_max_caregivers_per_patient
  before insert on public.patient_caregiver_links
  for each row
  execute function public.enforce_max_caregivers_per_patient();

-- ---------------------------------------------------------------------------
-- Canje de código: respeta el límite (mensaje claro)
-- ---------------------------------------------------------------------------
create or replace function public.redeem_link_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  normalized text;
  link_row public.link_codes%rowtype;
  link_count int;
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

  select count(*) into link_count
  from public.patient_caregiver_links
  where patient_id = link_row.patient_id;

  if link_count >= 3 then
    raise exception 'Esta persona ya tiene el máximo de 3 cuidadores vinculados';
  end if;

  if exists (
    select 1 from public.patient_caregiver_links
    where patient_id = link_row.patient_id
      and caregiver_id = auth.uid()
  ) then
    update public.link_codes
    set consumed_at = now()
    where id = link_row.id;
    raise exception 'Esta persona ya está vinculada';
  end if;

  insert into public.patient_caregiver_links (patient_id, caregiver_id)
  values (link_row.patient_id, auth.uid());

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

-- ---------------------------------------------------------------------------
-- Autorización para enviar informes por email
-- ---------------------------------------------------------------------------
create or replace function public.can_send_patient_report(p_patient_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select
    auth.uid() is not null
    and (
      auth.uid() = p_patient_id
      or exists (
        select 1
        from public.patient_caregiver_links l
        where l.patient_id = p_patient_id
          and l.caregiver_id = auth.uid()
      )
    );
$$;

revoke all on function public.can_send_patient_report(uuid) from public;
grant execute on function public.can_send_patient_report(uuid) to authenticated;
