-- Crear bucket avatars y políticas de acceso
-- Ejecutar en Supabase SQL Editor si ya tienes la BD desplegada

insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- Cada usuario puede subir archivos SOLO en su propia carpeta (userId/*)
create policy "avatars_insert" on storage.objects
    for insert with check (
        bucket_id = 'avatars'
        and auth.role() = 'authenticated'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

-- Cada usuario puede actualizar archivos en su propia carpeta
create policy "avatars_update" on storage.objects
    for update using (
        bucket_id = 'avatars'
        and auth.role() = 'authenticated'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

-- Lectura pública
create policy "avatars_read" on storage.objects
    for select using (bucket_id = 'avatars');
