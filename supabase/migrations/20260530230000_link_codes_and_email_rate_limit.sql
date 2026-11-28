-- Códigos de vinculación temporales (no exponer el UUID del perfil)
-- + registro de intentos de envío de email para rate limit en edge functions

-- ---------------------------------------------------------------------------
-- link_codes
-- ---------------------------------------------------------------------------
create table if not exists public.link_codes (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  code text not null,
  expires_at timestamptz not null,
  consumed_at timestamptz,
  created_at timestamptz not null default now(),
  constraint link_codes_code_format check (code ~ '^[A-Z0-9]{8}$')
);

create unique index if not exists link_codes_code_active_uidx
  on public.link_codes (code)
  where consumed_at is null;

create index if not exists link_codes_patient_id_idx
  on public.link_codes (patient_id);

alter table public.link_codes enable row level security;

drop policy if exists "Paciente ve sus códigos" on public.link_codes;
create policy "Paciente ve sus códigos"
  on public.link_codes for select
  using (auth.uid() = patient_id);

-- Sin INSERT/UPDATE/DELETE directo: solo RPCs security definer.

create or replace function public._generate_link_code()
returns text
language plpgsql
as $$
declare
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  result text := '';
  i int;
begin
  for i in 1..8 loop
    result := result || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
  end loop;
  return result;
end;
$$;

create or replace function public.create_my_link_code(p_hours int default 24)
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

  if p_hours is null or p_hours < 1 or p_hours > 168 then
    raise exception 'Validez del código no válida';
  end if;

  -- Invalida códigos activos previos (uno vigente a la vez).
  update public.link_codes
  set consumed_at = now()
  where patient_id = auth.uid()
    and consumed_at is null;

  v_expires := now() + make_interval(hours => p_hours);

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
    and consumed_at is null
    and expires_at > now()
  for update;

  if not found then
    raise exception 'Código no válido o caducado';
  end if;

  if link_row.patient_id = auth.uid() then
    raise exception 'No puedes vincularte contigo mismo';
  end if;

  if not public.profile_is_persona(link_row.patient_id) then
    raise exception 'Código no válido';
  end if;

  insert into public.patient_caregiver_links (patient_id, caregiver_id)
  values (link_row.patient_id, auth.uid())
  on conflict (patient_id, caregiver_id) do nothing;

  update public.link_codes
  set consumed_at = now()
  where id = link_row.id;

  return link_row.patient_id;
exception
  when unique_violation then
    raise exception 'Esta persona ya está vinculada';
end;
$$;

revoke all on function public.redeem_link_code(text) from public;
grant execute on function public.redeem_link_code(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Rate limit de envío de informes por email
-- ---------------------------------------------------------------------------
create table if not exists public.email_send_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create index if not exists email_send_attempts_user_created_idx
  on public.email_send_attempts (user_id, created_at desc);

alter table public.email_send_attempts enable row level security;

drop policy if exists "Usuario inserta sus intentos de email" on public.email_send_attempts;
create policy "Usuario inserta sus intentos de email"
  on public.email_send_attempts for insert
  with check (auth.uid() = user_id);

drop policy if exists "Usuario ve sus intentos de email" on public.email_send_attempts;
create policy "Usuario ve sus intentos de email"
  on public.email_send_attempts for select
  using (auth.uid() = user_id);

-- Limpieza opcional de intentos antiguos (mantiene la tabla pequeña)
create or replace function public.prune_email_send_attempts()
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.email_send_attempts
  where created_at < now() - interval '2 days';
$$;

revoke all on function public.prune_email_send_attempts() from public;
grant execute on function public.prune_email_send_attempts() to service_role;
