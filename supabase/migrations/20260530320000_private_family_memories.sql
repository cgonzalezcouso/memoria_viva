-- Endurecimiento: álbum familiar privado (sin lectura anónima).
-- La app resuelve URLs firmadas para persona/cuidadores vinculados.

update storage.buckets
set public = false
where id = 'family-memories';

drop policy if exists "Lectura pública del álbum familiar" on storage.objects;

drop policy if exists "Persona y cuidadores leen fotos del álbum" on storage.objects;
create policy "Persona y cuidadores leen fotos del álbum"
  on storage.objects for select
  using (
    bucket_id = 'family-memories'
    and auth.uid() is not null
    and public.can_manage_patient((storage.foldername(name))[1]::uuid)
  );
