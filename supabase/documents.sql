-- Documents rattachés aux projets : stockage privé, accès réservé au propriétaire
-- du projet et aux personnes invitées (éditeur en lecture et écriture, lecteur en lecture).
-- Le premier dossier d'un fichier est l'identifiant du projet cloud.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'project-docs', 'project-docs', false, 10485760,
  array[
    'application/pdf', 'image/jpeg', 'image/png', 'image/webp', 'image/heic',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'text/plain'
  ]
)
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

create or replace function can_access_project_doc(object_name text, for_write boolean)
returns boolean
language plpgsql
security definer
set search_path = public
stable
as $$
declare
  pid uuid;
begin
  begin
    pid := split_part(object_name, '/', 1)::uuid;
  exception when others then
    return false;
  end;
  if is_project_owner(pid) then
    return true;
  end if;
  if for_write then
    return coalesce(shared_role(pid), '') = 'editor';
  end if;
  return shared_role(pid) is not null;
end;
$$;

revoke all on function can_access_project_doc(text, boolean) from public, anon;
grant execute on function can_access_project_doc(text, boolean) to authenticated;

drop policy if exists "project_docs_select" on storage.objects;
drop policy if exists "project_docs_insert" on storage.objects;
drop policy if exists "project_docs_delete" on storage.objects;

create policy "project_docs_select" on storage.objects for select to authenticated
  using (bucket_id = 'project-docs' and can_access_project_doc(name, false));
create policy "project_docs_insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'project-docs' and can_access_project_doc(name, true));
create policy "project_docs_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'project-docs' and can_access_project_doc(name, true));
