-- Pegar en Supabase → SQL Editor → Run
-- Proyecto: memoria_viva (lstevooxegofrvlurosn)
-- Efecto: bucket family-memories privado + SELECT solo con vínculo.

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

-- Comprobación rápida:
-- select id, public from storage.buckets where id = 'family-memories';
