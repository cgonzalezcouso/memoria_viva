-- Hidratación, ánimo, chat, sueño, encargos y avisos de cita.

alter table public.caregiver_alerts
  drop constraint if exists caregiver_alerts_alert_type_check;

alter table public.caregiver_alerts
  add constraint caregiver_alerts_alert_type_check
  check (
    alert_type in (
      'medication_missed',
      'routine_incomplete',
      'appointment_tomorrow'
    )
  );

create table public.hydration_logs (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  log_date date not null default current_date,
  glasses integer not null default 0 check (glasses >= 0 and glasses <= 40),
  updated_at timestamptz not null default now(),
  unique (patient_id, log_date)
);

create table public.mood_entries (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  entry_date date not null default current_date,
  mood integer not null check (mood between 1 and 5),
  note text,
  created_at timestamptz not null default now(),
  unique (patient_id, entry_date)
);

create table public.family_messages (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  author_name text not null,
  body text not null check (char_length(btrim(body)) between 1 and 400),
  created_at timestamptz not null default now()
);

create table public.sleep_entries (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  sleep_date date not null default current_date,
  quality text not null check (quality in ('bien', 'regular', 'mal')),
  bedtime text,
  wake_time text,
  created_at timestamptz not null default now(),
  unique (patient_id, sleep_date)
);

create table public.errands (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  is_done boolean not null default false,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create index family_messages_patient_created_idx
  on public.family_messages (patient_id, created_at desc);

create index errands_patient_created_idx
  on public.errands (patient_id, created_at desc);

alter table public.hydration_logs enable row level security;
alter table public.mood_entries enable row level security;
alter table public.family_messages enable row level security;
alter table public.sleep_entries enable row level security;
alter table public.errands enable row level security;

create policy "Persona y cuidadores gestionan hidratación"
  on public.hydration_logs for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores gestionan ánimo"
  on public.mood_entries for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores leen chat"
  on public.family_messages for select
  using (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores escriben chat"
  on public.family_messages for insert
  with check (
    author_id = auth.uid()
    and public.can_manage_patient(patient_id)
  );

create policy "Autor borra su mensaje"
  on public.family_messages for delete
  using (author_id = auth.uid());

create policy "Persona y cuidadores gestionan sueño"
  on public.sleep_entries for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores gestionan encargos"
  on public.errands for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

grant select, insert, update, delete on public.hydration_logs to authenticated;
grant select, insert, update, delete on public.mood_entries to authenticated;
grant select, insert, delete on public.family_messages to authenticated;
grant select, insert, update, delete on public.sleep_entries to authenticated;
grant select, insert, update, delete on public.errands to authenticated;
grant select, insert, update on public.caregiver_alerts to authenticated;
