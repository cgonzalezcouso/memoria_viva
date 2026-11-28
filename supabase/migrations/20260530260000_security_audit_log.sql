-- Auditoría de eventos de seguridad: vínculos y envíos de informe.

create table if not exists public.security_audit_events (
  id uuid primary key default gen_random_uuid(),
  event_type text not null check (
    event_type in (
      'link_created',
      'link_removed',
      'report_email_sent',
      'link_code_created'
    )
  ),
  actor_id uuid references auth.users (id) on delete set null,
  patient_id uuid references public.profiles (id) on delete set null,
  caregiver_id uuid references public.profiles (id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists security_audit_events_patient_created_idx
  on public.security_audit_events (patient_id, created_at desc);

create index if not exists security_audit_events_actor_created_idx
  on public.security_audit_events (actor_id, created_at desc);

alter table public.security_audit_events enable row level security;

-- Lectura: la persona ve eventos propios; el cuidador ve los de personas vinculadas
-- o donde él es actor/cuidador.
drop policy if exists "Lectura auditoría propia o vinculada" on public.security_audit_events;
create policy "Lectura auditoría propia o vinculada"
  on public.security_audit_events for select
  using (
    auth.uid() = patient_id
    or auth.uid() = caregiver_id
    or auth.uid() = actor_id
    or exists (
      select 1
      from public.patient_caregiver_links l
      where l.patient_id = security_audit_events.patient_id
        and l.caregiver_id = auth.uid()
    )
  );

-- Sin INSERT directo desde el cliente: solo funciones security definer / triggers.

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
    'link_code_created'
  ) then
    raise exception 'Tipo de evento no válido';
  end if;

  -- Solo se puede auditar informe de una persona a la que se tiene acceso.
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

create or replace function public.audit_patient_caregiver_link_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.security_audit_events (
      event_type, actor_id, patient_id, caregiver_id, metadata
    ) values (
      'link_created',
      auth.uid(),
      new.patient_id,
      new.caregiver_id,
      jsonb_build_object('link_id', new.id)
    );
    return new;
  elsif tg_op = 'DELETE' then
    insert into public.security_audit_events (
      event_type, actor_id, patient_id, caregiver_id, metadata
    ) values (
      'link_removed',
      auth.uid(),
      old.patient_id,
      old.caregiver_id,
      jsonb_build_object('link_id', old.id)
    );
    return old;
  end if;
  return null;
end;
$$;

drop trigger if exists trg_audit_patient_caregiver_links on public.patient_caregiver_links;
create trigger trg_audit_patient_caregiver_links
  after insert or delete on public.patient_caregiver_links
  for each row
  execute function public.audit_patient_caregiver_link_change();

-- Audita generación de códigos de vinculación.
-- DROP previo: no se puede renombrar p_hours → p_minutes con CREATE OR REPLACE.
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

  if p_minutes is null or p_minutes < 5 or p_minutes > 120 then
    raise exception 'Validez del código no válida';
  end if;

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

  insert into public.security_audit_events (
    event_type, actor_id, patient_id, metadata
  ) values (
    'link_code_created',
    auth.uid(),
    auth.uid(),
    jsonb_build_object(
      'expires_at', v_expires,
      'minutes', p_minutes
    )
  );

  return query select v_code, v_expires;
end;
$$;

revoke all on function public.create_my_link_code(int) from public;
grant execute on function public.create_my_link_code(int) to authenticated;
