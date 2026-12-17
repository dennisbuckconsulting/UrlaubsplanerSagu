-- Urlaubsplaner Version 3 – nur hinterlegte E-Mail-Adressen dürfen ein Konto anlegen.
-- Erlaubt sind Adressen, die der Chef unter "Mitarbeiter" eingetragen hat, sowie Chef-Adressen (Tabelle bosses).
-- Reihenfolge beim Neuaufsetzen: nach schema.sql und notifications.sql.
create or replace function public.check_signup_allowed() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.email is null
     or not (exists (select 1 from public.employees e where e.email is not null and lower(e.email) = lower(new.email))
             or exists (select 1 from public.bosses b where lower(b.email) = lower(new.email))) then
    raise exception 'URLAUB_NICHT_FREIGEGEBEN: Diese E-Mail-Adresse ist nicht freigeschaltet.';
  end if;
  return new;
end $$;
revoke all on function public.check_signup_allowed() from public, anon, authenticated;

drop trigger if exists check_signup_allowed on auth.users;
create trigger check_signup_allowed before insert or update of email on auth.users
  for each row execute function public.check_signup_allowed();
