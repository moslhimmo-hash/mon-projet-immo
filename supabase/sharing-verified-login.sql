-- Cozimo — protection du partage : une invitation n'est acceptée que si la session
-- vient d'une connexion qui prouve la possession de l'email (lien magique, code email, Google).
-- A exécuter dans Supabase (SQL Editor), après sharing.sql. Rejouable.

create or replace function has_verified_login()
returns boolean
language sql
stable
as $$
  select coalesce(auth.jwt() -> 'amr', '[]'::jsonb) @> '[{"method":"otp"}]'::jsonb
      or coalesce(auth.jwt() -> 'amr', '[]'::jsonb) @> '[{"method":"magiclink"}]'::jsonb
      or coalesce(auth.jwt() -> 'amr', '[]'::jsonb) @> '[{"method":"oauth"}]'::jsonb;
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
    and has_verified_login()
  limit 1;
$$;

drop policy if exists "Invitee reads own invitations" on project_shares;
create policy "Invitee reads own invitations"
on project_shares for select
using (email = lower(coalesce(auth.jwt() ->> 'email', '')) and has_verified_login());
