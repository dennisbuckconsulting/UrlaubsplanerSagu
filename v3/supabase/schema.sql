-- Urlaubsplaner Version 3 – Datenbank-Grundgerüst (identisch zu Version 2)
-- Reihenfolge beim Neuaufsetzen: 1. schema.sql  2. notifications.sql  3. Daten übernehmen
create table if not exists public.employees (
  id text primary key, name text not null, dept text not null,
  role text not null default 'employee' check (role in ('employee','boss')),
  ent numeric not null default 30, carry numeric not null default 0, email text);
create unique index if not exists employees_email_key on public.employees (lower(email));

create table if not exists public.requests (
  id text primary key, emp text not null,
  type text not null check (type in ('urlaub','sonder','gleit','home','schule','krank')),
  start_date date not null, end_date date not null,
  half_start boolean not null default false, half_end boolean not null default false,
  sub text not null default '', note text not null default '',
  status text not null default 'pending' check (status in ('pending','approved','rejected','storno','cancelled','withdrawn')),
  reply text not null default '', created timestamptz not null default now(),
  decided timestamptz, decided_by text, check (end_date >= start_date));

create table if not exists public.settings (id text primary key, land text not null default 'NW');

alter table public.employees enable row level security;
alter table public.requests  enable row level security;
alter table public.settings  enable row level security;

create table if not exists public.bosses (email text primary key);
alter table public.bosses enable row level security;

create or replace function public.is_boss() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.bosses b where lower(b.email) = lower(coalesce(auth.jwt() ->> 'email','')));
$$;

create or replace function public.my_emp_id() returns text
language sql stable security definer set search_path = '' as $$
  select e.id from public.employees e
  where e.email is not null and lower(e.email) = lower(coalesce(auth.jwt() ->> 'email','')) limit 1;
$$;

create or replace function public.team_requests() returns setof public.requests
language sql stable security definer set search_path = '' as $$
  with me as (select public.my_emp_id() as id, public.is_boss() as boss)
  select r.id, r.emp,
    case when r.type = 'krank' and not me.boss and r.emp is distinct from me.id then 'abwesend' else r.type end,
    r.start_date, r.end_date, r.half_start, r.half_end, r.sub,
    case when me.boss or r.emp = me.id then r.note else '' end,
    r.status,
    case when me.boss or r.emp = me.id then r.reply else '' end,
    r.created, r.decided, r.decided_by
  from public.requests r, me
  where me.id is not null or me.boss;
$$;

create or replace function public.guard_request_update() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or public.is_boss() then return new; end if;
  if new.emp <> old.emp or new.type <> old.type or new.start_date <> old.start_date or new.end_date <> old.end_date
     or new.half_start <> old.half_start or new.half_end <> old.half_end or new.reply <> old.reply then
    raise exception 'Mitarbeitende dürfen nur den Status ändern';
  end if;
  return new;
end $$;
create trigger guard_request_update before update on public.requests for each row execute function public.guard_request_update();

revoke all on function public.is_boss() from public, anon;
revoke all on function public.my_emp_id() from public, anon;
revoke all on function public.team_requests() from public, anon;
revoke all on function public.guard_request_update() from public, anon, authenticated;
grant execute on function public.is_boss(), public.my_emp_id(), public.team_requests() to authenticated;
revoke all on public.employees, public.requests, public.settings, public.bosses from anon;

create policy "staff read employees" on public.employees for select to authenticated
  using ((select public.my_emp_id()) is not null or (select public.is_boss()));
create policy "staff read settings" on public.settings for select to authenticated
  using ((select public.my_emp_id()) is not null or (select public.is_boss()));
create policy "boss employees" on public.employees for all to authenticated using ((select public.is_boss())) with check ((select public.is_boss()));
create policy "boss requests" on public.requests for all to authenticated using ((select public.is_boss())) with check ((select public.is_boss()));
create policy "boss settings" on public.settings for all to authenticated using ((select public.is_boss())) with check ((select public.is_boss()));
create policy "own read requests" on public.requests for select to authenticated
  using (emp = (select public.my_emp_id()));
create policy "own insert requests" on public.requests for insert to authenticated
  with check (emp = (select public.my_emp_id()) and status = 'pending' and type <> 'krank' and decided is null);
create policy "own update requests" on public.requests for update to authenticated
  using (emp = (select public.my_emp_id()) and status in ('pending','approved'))
  with check (emp = (select public.my_emp_id()) and status in ('withdrawn','storno'));

alter publication supabase_realtime add table public.employees, public.requests, public.settings;
