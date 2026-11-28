-- Día a día: toma de medicación, rutinas que se repiten, avisos,
-- notas, citas, contacto de ayuda y relato del álbum familiar.

create or replace function public.can_manage_patient(p_patient_id uuid)
returns boolean
language sql
stable
security invoker
set search_path = public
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

revoke all on function public.can_manage_patient(uuid) from public, anon;
grant execute on function public.can_manage_patient(uuid) to authenticated;

alter table public.family_memories
  add column if not exists story text;

create table public.routine_templates (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  scheduled_time text not null,
  notes text,
  days_of_week smallint[] not null default array[1, 2, 3, 4, 5, 6, 7]::smallint[],
  active boolean not null default true,
  created_at timestamptz not null default now(),
  constraint routine_templates_days_check check (
    cardinality(days_of_week) > 0
    and days_of_week <@ array[1, 2, 3, 4, 5, 6, 7]::smallint[]
  )
);

alter table public.routine_tasks
  add column if not exists template_id uuid references public.routine_templates (id) on delete set null;

create unique index if not exists routine_tasks_template_day_uidx
  on public.routine_tasks (patient_id, template_id, task_date)
  where template_id is not null;

create table public.routine_day_generations (
  patient_id uuid not null references public.profiles (id) on delete cascade,
  task_date date not null,
  primary key (patient_id, task_date)
);

create table public.medication_intakes (
  id uuid primary key default gen_random_uuid(),
  medication_id uuid not null references public.medications (id) on delete cascade,
  patient_id uuid not null references public.profiles (id) on delete cascade,
  intake_date date not null default current_date,
  status text not null default 'taken' check (status in ('taken', 'skipped')),
  recorded_at timestamptz not null default now(),
  unique (medication_id, intake_date)
);

create table public.caregiver_alerts (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  alert_type text not null check (
    alert_type in ('medication_missed', 'routine_incomplete')
  ),
  message text not null,
  alert_date date not null default current_date,
  dedupe_key text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  unique (patient_id, dedupe_key)
);

create table public.daily_notes (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  author_name text not null,
  body text not null check (char_length(btrim(body)) between 1 and 500),
  note_date date not null default current_date,
  created_at timestamptz not null default now()
);

create table public.appointments (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  scheduled_at timestamptz not null,
  location text,
  notes text,
  created_at timestamptz not null default now()
);

create table public.help_contacts (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles (id) on delete cascade,
  display_name text not null,
  phone text not null,
  relationship text,
  is_primary boolean not null default false,
  created_at timestamptz not null default now()
);

create index medication_intakes_patient_date_idx
  on public.medication_intakes (patient_id, intake_date);

create index caregiver_alerts_patient_created_idx
  on public.caregiver_alerts (patient_id, created_at desc);

create index daily_notes_patient_date_idx
  on public.daily_notes (patient_id, note_date desc, created_at desc);

create index appointments_patient_when_idx
  on public.appointments (patient_id, scheduled_at);

create index help_contacts_patient_idx
  on public.help_contacts (patient_id);

alter table public.routine_templates enable row level security;
alter table public.routine_day_generations enable row level security;
alter table public.medication_intakes enable row level security;
alter table public.caregiver_alerts enable row level security;
alter table public.daily_notes enable row level security;
alter table public.appointments enable row level security;
alter table public.help_contacts enable row level security;

create policy "Persona y cuidadores gestionan plantillas"
  on public.routine_templates for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores registran la generación del día"
  on public.routine_day_generations for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores registran tomas"
  on public.medication_intakes for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores ven avisos"
  on public.caregiver_alerts for select
  using (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores crean avisos"
  on public.caregiver_alerts for insert
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores marcan avisos"
  on public.caregiver_alerts for update
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores leen notas"
  on public.daily_notes for select
  using (public.can_manage_patient(patient_id));

create policy "Cada quien escribe sus notas"
  on public.daily_notes for insert
  with check (
    author_id = auth.uid()
    and public.can_manage_patient(patient_id)
  );

create policy "Cada quien borra sus notas"
  on public.daily_notes for delete
  using (author_id = auth.uid());

create policy "Persona y cuidadores gestionan citas"
  on public.appointments for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

create policy "Persona y cuidadores gestionan la ayuda"
  on public.help_contacts for all
  using (public.can_manage_patient(patient_id))
  with check (public.can_manage_patient(patient_id));

grant select, insert, update, delete on public.routine_templates to authenticated;
grant select, insert, update, delete on public.routine_day_generations to authenticated;
grant select, insert, update, delete on public.medication_intakes to authenticated;
grant select, insert, update on public.caregiver_alerts to authenticated;
grant select, insert, delete on public.daily_notes to authenticated;
grant select, insert, update, delete on public.appointments to authenticated;
grant select, insert, update, delete on public.help_contacts to authenticated;
