-- Urlaubsplaner – Supabase-Schema
-- Zugang nur mit Login (Supabase Auth). Ein Login gehört zu dem Mitarbeiter mit derselben E-Mail (employees.email).
-- Mitarbeitende: eigene Anträge stellen/zurückziehen/stornieren; Team-Kalender über team_requests()
--   (Krankheit anderer erscheint als "abwesend", fremde Bemerkungen leer).
-- Chef (E-Mail in public.bosses): alles. Anonym: kein Zugriff.

create table if not exists public.employees (
  id    text primary key,
  name  text not null,
  dept  text not null,
  role  text not null default 'employee' check (role in ('employee','boss')),
  ent   numeric not null default 30,
  carry numeric not null default 0,
  email text
);
create unique index if not exists employees_email_key on public.employees (lower(email));

create table if not exists public.requests (
  id          text primary key,
  emp         text not null,
  type        text not null check (type in ('urlaub','sonder','gleit','home','schule','krank')),
  start_date  date not null,
  end_date    date not null,
  half_start  boolean not null default false,
  half_end    boolean not null default false,
  sub         text not null default '',
  note        text not null default '',
  status      text not null default 'pending' check (status in ('pending','approved','rejected','storno','cancelled','withdrawn')),
  reply       text not null default '',
  created     timestamptz not null default now(),
  decided     timestamptz,
  decided_by  text,
  check (end_date >= start_date)
);

create table if not exists public.settings (
  id   text primary key,
  land text not null default 'NW'
);

alter table public.employees enable row level security;
alter table public.requests  enable row level security;
alter table public.settings  enable row level security;

-- Chef: angemeldet UND E-Mail in public.bosses (per API nicht les-/änderbar)
create table if not exists public.bosses (email text primary key);
alter table public.bosses enable row level security;
create or replace function public.is_boss() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.bosses b where lower(b.email) = lower(coalesce(auth.jwt() ->> 'email','')));
$$;
-- Chef freischalten:  insert into public.bosses (email) values ('chef@firma.de');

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
drop trigger if exists guard_request_update on public.requests;
create trigger guard_request_update before update on public.requests for each row execute function public.guard_request_update();

revoke all on function public.is_boss() from public, anon;
revoke all on function public.my_emp_id() from public, anon;
revoke all on function public.team_requests() from public, anon;
revoke all on function public.guard_request_update() from public, anon, authenticated;
grant execute on function public.is_boss(), public.my_emp_id(), public.team_requests() to authenticated;
revoke all on public.employees, public.requests, public.settings, public.bosses from anon;

drop policy if exists "staff read employees" on public.employees;
create policy "staff read employees" on public.employees for select to authenticated
  using ((select public.my_emp_id()) is not null or (select public.is_boss()));
drop policy if exists "staff read settings" on public.settings;
create policy "staff read settings" on public.settings for select to authenticated
  using ((select public.my_emp_id()) is not null or (select public.is_boss()));

drop policy if exists "boss employees" on public.employees;
create policy "boss employees" on public.employees for all to authenticated using ((select public.is_boss())) with check ((select public.is_boss()));
drop policy if exists "boss requests" on public.requests;
create policy "boss requests" on public.requests for all to authenticated using ((select public.is_boss())) with check ((select public.is_boss()));
drop policy if exists "boss settings" on public.settings;
create policy "boss settings" on public.settings for all to authenticated using ((select public.is_boss())) with check ((select public.is_boss()));

-- Mitarbeitende: nur eigene Anträge lesen/stellen, offene zurückziehen, genehmigte zur Stornierung melden
drop policy if exists "own read requests" on public.requests;
create policy "own read requests" on public.requests for select to authenticated
  using (emp = (select public.my_emp_id()));
drop policy if exists "own insert requests" on public.requests;
create policy "own insert requests" on public.requests for insert to authenticated
  with check (emp = (select public.my_emp_id()) and status = 'pending' and type <> 'krank' and decided is null);
drop policy if exists "own update requests" on public.requests;
create policy "own update requests" on public.requests for update to authenticated
  using (emp = (select public.my_emp_id()) and status in ('pending','approved'))
  with check (emp = (select public.my_emp_id()) and status in ('withdrawn','storno'));

-- Live-Aktualisierung
do $$ begin
  begin alter publication supabase_realtime add table public.employees; exception when others then null; end;
  begin alter publication supabase_realtime add table public.requests;  exception when others then null; end;
  begin alter publication supabase_realtime add table public.settings;  exception when others then null; end;
end $$;

-- Beispieldaten
insert into public.settings (id, land) values ('main','NW') on conflict (id) do nothing;

insert into public.employees (id, name, dept, role, ent, carry) values
 ('c00','Thomas Berger','Geschäftsführung','boss',30,0),
 ('e01','Anna Schneider','Vertrieb','employee',30,4),
 ('e02','Markus Weber','Vertrieb','employee',28,2),
 ('e03','Julia Fischer','Vertrieb','employee',30,0),
 ('e04','Stefan Wagner','Technik','employee',30,5),
 ('e05','Laura Becker','Technik','employee',30,1),
 ('e06','Daniel Hoffmann','Technik','employee',27,0),
 ('e07','Sarah Koch','Verwaltung','employee',30,3),
 ('e08','Michael Richter','Verwaltung','employee',25,0),
 ('e09','Lisa Klein','Lager','employee',30,2),
 ('e10','Jan Wolf','Lager','employee',26,0)
on conflict (id) do nothing;

insert into public.requests (id, emp, type, start_date, end_date, half_start, sub, note, status, reply, created) values
 ('r01','e01','urlaub','2026-08-03','2026-08-14',false,'','','approved','','2026-06-01T09:00Z'),
 ('r02','e01','urlaub','2026-12-21','2026-12-31',false,'e03','Weihnachten mit der Familie','pending','','2026-11-20T09:00Z'),
 ('r03','e02','urlaub','2026-12-21','2026-12-23',false,'','','pending','','2026-11-28T09:00Z'),
 ('r04','e02','urlaub','2026-05-26','2026-05-29',false,'','','approved','','2026-04-10T09:00Z'),
 ('r05','e03','urlaub','2026-09-07','2026-09-18',false,'','','approved','','2026-07-15T09:00Z'),
 ('r06','e03','urlaub','2026-11-20','2026-11-20',true,'','','approved','','2026-11-07T09:00Z'),
 ('r07','e03','urlaub','2027-05-10','2027-05-21',false,'e01','Hochzeitsreise','pending','','2026-12-01T09:00Z'),
 ('r08','e04','urlaub','2026-07-06','2026-07-24',false,'','','approved','','2026-05-02T09:00Z'),
 ('r09','e04','urlaub','2027-01-04','2027-01-08',false,'e05','','pending','','2026-12-03T09:00Z'),
 ('r10','e05','urlaub','2026-12-28','2026-12-30',false,'','','approved','','2026-10-20T09:00Z'),
 ('r11','e05','home','2026-12-11','2026-12-11',false,'','','approved','','2026-12-02T09:00Z'),
 ('r12','e06','urlaub','2026-04-07','2026-04-17',false,'','','approved','','2026-02-10T09:00Z'),
 ('r13','e06','krank','2026-12-07','2026-12-08',false,'','Krankmeldung liegt vor','approved','','2026-12-07T08:00Z'),
 ('r14','e06','urlaub','2027-02-15','2027-02-19',false,'e05','Skiurlaub','pending','','2026-12-04T09:00Z'),
 ('r15','e07','urlaub','2026-10-12','2026-10-16',false,'','','approved','','2026-08-30T09:00Z'),
 ('r16','e07','urlaub','2027-03-29','2027-04-09',false,'e08','Osterferien','pending','','2026-12-05T09:00Z'),
 ('r17','e08','urlaub','2026-06-08','2026-06-19',false,'','','approved','','2026-04-22T09:00Z'),
 ('r18','e08','urlaub','2026-12-14','2026-12-15',false,'','','rejected','Jahresabschluss – bitte nach dem 18.12.','2026-11-25T09:00Z'),
 ('r19','e09','urlaub','2026-12-07','2026-12-11',false,'e10','','approved','','2026-10-28T09:00Z'),
 ('r20','e09','urlaub','2027-01-25','2027-01-29',false,'','Reise fällt aus','storno','','2026-11-12T09:00Z'),
 ('r21','e10','urlaub','2026-08-17','2026-08-28',false,'','','approved','','2026-06-18T09:00Z'),
 ('r22','e10','schule','2026-12-09','2026-12-10',false,'','Blockunterricht','approved','','2026-09-01T09:00Z')
on conflict (id) do nothing;
