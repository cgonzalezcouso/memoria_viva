-- Confirmación de citas, Storage del álbum y privilegios.

alter table public.appointments
  add column if not exists status text not null default 'scheduled';

alter table public.appointments
  drop constraint if exists appointments_status_check;

alter table public.appointments
  add constraint appointments_status_check
  check (status in ('scheduled', 'attended', 'postponed'));

alter table public.appointments
  add column if not exists confirmed_at timestamptz;

-- Fotos del álbum familiar en Storage.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'family-memories',
  'family-memories',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Lectura pública del álbum familiar" on storage.objects;
create policy "Lectura pública del álbum familiar"
  on storage.objects for select
  using (bucket_id = 'family-memories');

drop policy if exists "Persona y cuidadores suben fotos del álbum" on storage.objects;
create policy "Persona y cuidadores suben fotos del álbum"
  on storage.objects for insert
  with check (
    bucket_id = 'family-memories'
    and auth.uid() is not null
    and public.can_manage_patient((storage.foldername(name))[1]::uuid)
  );

drop policy if exists "Persona y cuidadores actualizan fotos del álbum" on storage.objects;
create policy "Persona y cuidadores actualizan fotos del álbum"
  on storage.objects for update
  using (
    bucket_id = 'family-memories'
    and auth.uid() is not null
    and public.can_manage_patient((storage.foldername(name))[1]::uuid)
  );

drop policy if exists "Persona y cuidadores borran fotos del álbum" on storage.objects;
create policy "Persona y cuidadores borran fotos del álbum"
  on storage.objects for delete
  using (
    bucket_id = 'family-memories'
    and auth.uid() is not null
    and public.can_manage_patient((storage.foldername(name))[1]::uuid)
  );

grant select, insert, update, delete on public.appointments to authenticated;
grant select, insert, update, delete on public.help_contacts to authenticated;
grant select, insert, update, delete on public.medication_intakes to authenticated;
grant select, insert, update, delete on public.routine_templates to authenticated;
grant select, insert, update, delete on public.routine_day_generations to authenticated;
grant select, insert, update on public.caregiver_alerts to authenticated;
grant select, insert, delete on public.daily_notes to authenticated;
