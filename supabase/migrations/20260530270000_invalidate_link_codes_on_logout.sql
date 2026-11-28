-- Invalida códigos de vinculación activos de la persona al cerrar sesión.

alter table public.security_audit_events
  drop constraint if exists security_audit_events_event_type_check;

alter table public.security_audit_events
  add constraint security_audit_events_event_type_check
  check (
    event_type in (
      'link_created',
      'link_removed',
      'report_email_sent',
      'link_code_created',
      'link_codes_invalidated'
    )
  );

create or replace function public.invalidate_my_link_codes()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  updated_count integer;
begin
  if auth.uid() is null then
    return 0;
  end if;

  update public.link_codes
  set consumed_at = now()
  where patient_id = auth.uid()
    and consumed_at is null
    and expires_at > now();

  get diagnostics updated_count = row_count;

  if updated_count > 0 then
    insert into public.security_audit_events (
      event_type,
      actor_id,
      patient_id,
      metadata
    ) values (
      'link_codes_invalidated',
      auth.uid(),
      auth.uid(),
      jsonb_build_object(
        'action', 'invalidated_on_logout',
        'count', updated_count
      )
    );
  end if;

  return updated_count;
end;
$$;

revoke all on function public.invalidate_my_link_codes() from public;
grant execute on function public.invalidate_my_link_codes() to authenticated;

-- Amplía el catálogo permitido en log_security_event.
create or replace function public.log_security_event(
  p_event_type text,
  p_patient_id uuid default null,
  p_caregiver_id uuid default null,
  p_metadata jsonb default '{}'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  new_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Usuario no autenticado';
  end if;

  if p_event_type not in (
    'link_created',
    'link_removed',
    'report_email_sent',
    'link_code_created',
    'link_codes_invalidated'
  ) then
    raise exception 'Tipo de evento no válido';
  end if;

  if p_event_type = 'report_email_sent' then
    if p_patient_id is null or not public.can_send_patient_report(p_patient_id) then
      raise exception 'No autorizado para registrar este evento';
    end if;
  end if;

  insert into public.security_audit_events (
    event_type,
    actor_id,
    patient_id,
    caregiver_id,
    metadata
  )
  values (
    p_event_type,
    auth.uid(),
    p_patient_id,
    p_caregiver_id,
    coalesce(p_metadata, '{}'::jsonb)
  )
  returning id into new_id;

  return new_id;
end;
$$;

revoke all on function public.log_security_event(text, uuid, uuid, jsonb) from public;
grant execute on function public.log_security_event(text, uuid, uuid, jsonb) to authenticated;
