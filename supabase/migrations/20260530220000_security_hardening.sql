-- Endurecimiento de seguridad:
-- 1) Eliminar enumeración masiva de perfiles (cuidadores veían todos los 'persona')
-- 2) Lookup de vinculación solo por UUID exacto vía RPC
-- 3) profiles: sin INSERT/DELETE desde el cliente (trigger + ensure_my_profile)
-- 4) cron_config: RLS estricta (solo service_role)

-- ---------------------------------------------------------------------------
-- profiles: políticas más restrictivas
-- ---------------------------------------------------------------------------
drop policy if exists "Usuarios gestionan su perfil" on public.profiles;
drop policy if exists "Buscar personas para vincular" on public.profiles;

create policy "Usuarios ven su propio perfil"
  on public.profiles for select
  using (auth.uid() = id);

create policy "Usuarios actualizan su propio perfil"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- ---------------------------------------------------------------------------
-- Lookup seguro para vincular (sin listar el directorio de personas)
-- ---------------------------------------------------------------------------
create or replace function public.lookup_persona_for_link(p_patient_id uuid)
returns table (id uuid, full_name text, role public.user_role)
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Usuario no autenticado';
  end if;

  if not public.current_user_is_caregiver() then
    raise exception 'Solo cuidadores pueden buscar personas';
  end if;

  return query
  select p.id, p.full_name, p.role
  from public.profiles p
  where p.id = p_patient_id
    and p.role = 'persona'::public.user_role;
end;
$$;

revoke all on function public.lookup_persona_for_link(uuid) from public;
grant execute on function public.lookup_persona_for_link(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- cron_config: defensa en profundidad
-- ---------------------------------------------------------------------------
alter table public.cron_config enable row level security;

drop policy if exists "Service role only cron_config" on public.cron_config;

-- Sin políticas para anon/authenticated => denegado por RLS.
-- service_role bypassa RLS en Supabase.
revoke all on public.cron_config from anon, authenticated;
grant all on public.cron_config to service_role;
