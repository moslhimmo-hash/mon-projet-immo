-- Cozimo: suppression de son propre compte (RGPD, droit à l'effacement).
-- Supprime l'utilisateur connecté et, par cascade, ses projets et les partages de ses projets.
-- Retire aussi les invitations reçues sur les projets d'autres personnes.
-- Ne peut concerner que l'utilisateur qui appelle la fonction.

create or replace function delete_my_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  uid uuid := auth.uid();
  mail text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if uid is null then
    raise exception 'Non authentifié';
  end if;
  if mail <> '' then
    delete from public.project_shares where email = mail;
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke all on function delete_my_account() from public, anon;
grant execute on function delete_my_account() to authenticated;
