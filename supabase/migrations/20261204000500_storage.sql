-- 0005: private Storage buckets. Photos are never public; access uses signed URLs and is limited to family members.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('family-photos', 'family-photos', false, 10485760, array['image/jpeg','image/png','image/webp','image/heic','image/heif']),
  ('beta-screenshots', 'beta-screenshots', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = false;

-- family-photos path convention: '<family_id>/<journal_entry_id>/<random>.<ext>'
create policy family_photos_select on storage.objects for select to authenticated
  using (bucket_id = 'family-photos' and public.is_family_member(public.try_uuid((storage.foldername(name))[1])));
create policy family_photos_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'family-photos' and public.is_family_member(public.try_uuid((storage.foldername(name))[1])));
create policy family_photos_update on storage.objects for update to authenticated
  using (bucket_id = 'family-photos' and public.is_family_member(public.try_uuid((storage.foldername(name))[1])));
create policy family_photos_delete on storage.objects for delete to authenticated
  using (bucket_id = 'family-photos' and public.is_family_member(public.try_uuid((storage.foldername(name))[1])));

-- beta-screenshots path convention: '<user_id>/<random>.<ext>' — users can upload/read their own only.
create policy beta_screens_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'beta-screenshots' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy beta_screens_select on storage.objects for select to authenticated
  using (bucket_id = 'beta-screenshots' and ((storage.foldername(name))[1] = (select auth.uid())::text or public.is_app_admin()));
