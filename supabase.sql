-- Trafik Var: ortak mesajlar. Supabase > SQL Editor'a yapıştırıp bir kez çalıştır. Tekrar çalıştırmak veri silmez.
-- Tablolar dışarıya kapalıdır; uygulama yalnızca aşağıdaki işlemleri çağırabilir.
create table if not exists public.notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 2 and 24),
  kind text not null check (kind in ('kaza','yol','trafik','polis','sohbet')),
  body text not null check (char_length(body) between 1 and 180),
  lng double precision not null check (lng between 28.0 and 29.85),
  lat double precision not null check (lat between 40.6 and 41.5),
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notes_time on public.notes (created_at);
create index if not exists notes_user on public.notes (user_id, created_at);
create table if not exists public.reactions (
  note_id uuid not null references public.notes(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  v smallint not null check (v between 0 and 2),
  primary key (note_id, user_id)
);
create table if not exists public.reports (
  note_id uuid not null references public.notes(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  primary key (note_id, user_id)
);
alter table public.notes enable row level security;
alter table public.reactions enable row level security;
alter table public.reports enable row level security;
revoke all on public.notes, public.reactions, public.reports from public, anon, authenticated;

-- Son 3 saatin mesajları. Kullanıcı kimliği dışarı verilmez.
create or replace function public.tv_feed() returns json
language sql stable security definer set search_path = '' as $$
  select coalesce(json_agg(row_to_json(satir)), '[]'::json) from (
    select n.id, n.name as u, n.kind as k, n.body as x, n.lng, n.lat,
      floor(extract(epoch from n.created_at) * 1000)::bigint as t,
      coalesce(n.user_id = auth.uid(), false) as me,
      (select r.v from public.reactions r where r.note_id = n.id and r.user_id = auth.uid()) as my,
      (select json_build_array(count(*) filter (where r.v = 0), count(*) filter (where r.v = 1), count(*) filter (where r.v = 2))
         from public.reactions r where r.note_id = n.id and r.user_id is distinct from auth.uid()) as r
    from public.notes n
    where n.created_at > now() - interval '3 hours'
      and (not n.hidden or n.user_id = auth.uid())
      and not exists (select 1 from public.reports p where p.note_id = n.id and p.user_id = auth.uid())
    order by n.created_at desc limit 500) satir
$$;

-- Mesaj ekle: 10 dakikada en çok 5
create or replace function public.tv_post(p_name text, p_kind text, p_body text, p_lng double precision, p_lat double precision) returns uuid
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); i uuid;
begin
  if u is null then raise exception 'giris'; end if;
  perform pg_advisory_xact_lock(hashtextextended(u::text, 0));
  if (select count(*) from public.notes where user_id = u and created_at > now() - interval '10 minutes') >= 5 then raise exception 'cok_hizli'; end if;
  delete from public.notes where created_at < now() - interval '1 day';
  insert into public.notes (user_id, name, kind, body, lng, lat)
    values (u, btrim(p_name), p_kind, btrim(p_body), p_lng, p_lat) returning id into i;
  return i;
end $$;

create or replace function public.tv_delete(p_id uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.notes where id = p_id and user_id = auth.uid()
$$;

-- Tepki: p_v boşsa geri al
create or replace function public.tv_react(p_id uuid, p_v integer) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'giris'; end if;
  if p_v is null then delete from public.reactions where note_id = p_id and user_id = auth.uid();
  else insert into public.reactions values (p_id, auth.uid(), p_v)
    on conflict (note_id, user_id) do update set v = excluded.v; end if;
end $$;

-- Şikâyet: 3 farklı kişi şikâyet edince mesaj herkesten gizlenir
create or replace function public.tv_report(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'giris'; end if;
  insert into public.reports values (p_id, auth.uid()) on conflict do nothing;
  if (select count(*) from public.reports where note_id = p_id) >= 3 then
    update public.notes set hidden = true where id = p_id; end if;
end $$;

-- Hesabı ve bütün verisini sil
create or replace function public.tv_leave() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'giris'; end if;
  delete from auth.users where id = auth.uid();
end $$;

revoke all on function public.tv_feed(), public.tv_post(text, text, text, double precision, double precision), public.tv_delete(uuid),
  public.tv_react(uuid, integer), public.tv_report(uuid), public.tv_leave() from public, anon, authenticated;
grant execute on function public.tv_feed() to anon, authenticated;
grant execute on function public.tv_post(text, text, text, double precision, double precision), public.tv_delete(uuid),
  public.tv_react(uuid, integer), public.tv_report(uuid), public.tv_leave() to authenticated;
notify pgrst, 'reload schema';
