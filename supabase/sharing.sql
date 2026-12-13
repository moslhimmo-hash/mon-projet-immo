-- Cozimo — partage de projets par invitation email.
-- A exécuter dans Supabase (Dashboard → SQL Editor), après schema.sql.
-- Script rejouable : peut être exécuté plusieurs fois sans erreur.

-- 1. Table des invitations -----------------------------------------------------
create table if not exists project_shares (
  id uuid default gen_random_uuid() primary key,
  project_id uuid not null references projects(id) on delete cascade,
  email text not null,
  role text not null default 'editor' check (role in ('editor', 'viewer')),
  created_at timestamptz default now(),
  unique (project_id, email)
);

create index if not exists project_shares_email_idx on project_shares (lower(email));
create index if not exists project_shares_project_idx on project_shares (project_id);

-- Les emails sont toujours stockés en minuscules.
create or replace function project_shares_lowercase_email()
returns trigger as $$
begin
  new.email = lower(trim(new.email));
  return new;
end;
$$ language plpgsql;

drop trigger if exists project_shares_lowercase_email_trg on project_shares;
create trigger project_shares_lowercase_email_trg
before insert or update on project_shares
for each row execute function project_shares_lowercase_email();

-- 2. Fonctions utilitaires -------------------------------------------------------
-- security definer : évite la récursion infinie entre les règles de "projects"
-- et celles de "project_shares" (chacune lisant l'autre table).
create or replace function is_project_owner(pid uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from projects where id = pid and user_id = auth.uid()
  );
$$;

create or replace function shared_role(pid uuid)
returns text
language sql
security definer
set search_path = public
stable
as $$
  select role from project_shares
  where project_id = pid
    and email = lower(coalesce(auth.jwt() ->> 'email', ''))
  limit 1;
$$;

-- 3. Règles de sécurité (RLS) sur project_shares --------------------------------
alter table project_shares enable row level security;

drop policy if exists "Owner manages shares" on project_shares;
create policy "Owner manages shares"
on project_shares for all
using (is_project_owner(project_id))
with check (is_project_owner(project_id));

drop policy if exists "Invitee reads own invitations" on project_shares;
create policy "Invitee reads own invitations"
on project_shares for select
using (email = lower(coalesce(auth.jwt() ->> 'email', '')));

drop policy if exists "Invitee can leave a project" on project_shares;
create policy "Invitee can leave a project"
on project_shares for delete
using (email = lower(coalesce(auth.jwt() ->> 'email', '')));

-- 4. Règles supplémentaires sur projects ---------------------------------------
-- La règle existante ("Users can only access their own projects") reste en place.
drop policy if exists "Shared users can read project" on projects;
create policy "Shared users can read project"
on projects for select
using (shared_role(id) is not null);

drop policy if exists "Editors can update shared project" on projects;
create policy "Editors can update shared project"
on projects for update
using (shared_role(id) = 'editor')
with check (shared_role(id) = 'editor');

-- 5. Un éditeur ne peut pas s'approprier le projet --------------------------------
create or replace function projects_lock_owner()
returns trigger as $$
begin
  if new.user_id is distinct from old.user_id then
    raise exception 'Le propriétaire d''un projet ne peut pas être modifié.';
  end if;
  return new;
end;
$$ language plpgsql;

drop trigger if exists projects_lock_owner_trg on projects;
create trigger projects_lock_owner_trg
before update on projects
for each row execute function projects_lock_owner();
