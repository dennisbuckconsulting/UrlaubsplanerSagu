-- Urlaubsplaner Version 3 – Wachhalten des Free-Projekts.
-- Vercel ruft täglich /api/keepalive auf (vercel.json), das ruft public.keepalive() auf.
create table if not exists public.keepalive_log (id int primary key default 1 check (id = 1), last_ping timestamptz not null, pings bigint not null default 0);
alter table public.keepalive_log enable row level security;
revoke all on public.keepalive_log from anon, authenticated;
insert into public.keepalive_log (id, last_ping, pings) values (1, now(), 0) on conflict (id) do nothing;

create or replace function public.keepalive() returns timestamptz
language sql volatile security definer set search_path = '' as $$
  update public.keepalive_log set last_ping = now(), pings = pings + 1 where id = 1 returning last_ping;
$$;
revoke all on function public.keepalive() from public;
grant execute on function public.keepalive() to anon, authenticated;
