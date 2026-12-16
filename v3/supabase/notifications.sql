-- Urlaubsplaner v2 – E-Mail-Benachrichtigungen (Projekt urlaubsplaner-v2)
-- Trigger auf public.requests ruft bei neuem Antrag oder Statuswechsel die Edge Function "notify" auf.
-- Die Function prüft das Geheimnis aus notify_config und verschickt über Resend oder Brevo.

create extension if not exists pg_net with schema extensions;

create table if not exists public.notify_config (
  id int primary key default 1 check (id = 1),
  url text not null,
  secret text not null
);
alter table public.notify_config enable row level security;
revoke all on public.notify_config from anon, authenticated;
insert into public.notify_config (id, url, secret)
values (1, 'https://pyhmdbswbzidoxkczxng.supabase.co/functions/v1/notify',
        replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''))
on conflict (id) do nothing;

create or replace function public.notify_request_change() returns trigger
language plpgsql security definer set search_path = '' as $$
declare c public.notify_config;
begin
  if tg_op = 'UPDATE' and new.status is not distinct from old.status then return new; end if;
  select * into c from public.notify_config where id = 1;
  if c.url is null then return new; end if;
  perform net.http_post(
    url := c.url,
    body := jsonb_build_object('type', tg_op, 'record', to_jsonb(new),
                               'old_record', case when tg_op = 'UPDATE' then to_jsonb(old) end),
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-webhook-secret', c.secret),
    timeout_milliseconds := 8000);
  return new;
end $$;
revoke all on function public.notify_request_change() from public, anon, authenticated;

drop trigger if exists notify_request_change on public.requests;
create trigger notify_request_change after insert or update on public.requests
  for each row execute function public.notify_request_change();
