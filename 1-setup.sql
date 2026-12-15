-- Golf organizer: database setup.
-- Paste this whole file into Supabase > SQL Editor and press Run. Running it again is safe.

-- 1. One table holds everything: events, players, contacts, rules and settings.
create table if not exists public.docs (
  col text not null,                 -- which kind of record: events, players, contacts, rules, config
  id text not null,                  -- the record's id
  data jsonb not null default '{}',  -- the record itself
  updated_at timestamptz not null default now(),
  primary key (col, id)
);

-- 2. The owner(s) of the app. Add your email with 3-make-me-owner.sql.
create table if not exists public.owners (email text primary key);

alter table public.docs enable row level security;
alter table public.owners enable row level security;   -- nobody can read or change this from the app

-- 3. Who is signed in, and are they an owner or a co-admin?
create or replace function public.my_email() returns text
language sql stable as $$ select lower(coalesce(auth.jwt()->>'email', '')) $$;

create or replace function public.is_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select my_email() <> '' and exists (select 1 from owners where lower(email) = my_email())
$$;

-- A co-admin is a player listed in config/app.admins whose Email 1 or Email 2 matches the signed-in email.
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select is_owner() or (my_email() <> '' and exists (
    select 1
    from docs cfg
    cross join lateral jsonb_array_elements_text(coalesce(cfg.data->'admins', '[]'::jsonb)) a(pid)
    join docs c on c.col = 'contacts' and c.id = a.pid
    where cfg.col = 'config' and cfg.id = 'app'
      and my_email() in (lower(coalesce(c.data->>'email', '')), lower(coalesce(c.data->>'email2', '')))
  ))
$$;

-- 4. Rules: anyone with the link can read everything except contact details.
--    Only admins can change things, and only the owner can change the co-admin list.
drop policy if exists docs_read on public.docs;
create policy docs_read on public.docs for select
  using (col <> 'contacts' or is_admin());

drop policy if exists docs_insert on public.docs;
create policy docs_insert on public.docs for insert
  with check (is_admin() and (col <> 'config' or is_owner()));

drop policy if exists docs_update on public.docs;
create policy docs_update on public.docs for update
  using (is_admin() and (col <> 'config' or is_owner()))
  with check (is_admin() and (col <> 'config' or is_owner()));

drop policy if exists docs_delete on public.docs;
create policy docs_delete on public.docs for delete
  using (is_admin() and (col <> 'config' or is_owner()));

-- 5. Helpers the app uses to update part of a record.
create or replace function public.jsonb_deep_merge(a jsonb, b jsonb) returns jsonb
language plpgsql immutable as $$
declare k text; v jsonb; r jsonb;
begin
  if a is null or jsonb_typeof(a) <> 'object' or jsonb_typeof(b) <> 'object' then return b; end if;
  r := a;
  for k, v in select * from jsonb_each(b) loop
    if jsonb_typeof(r->k) = 'object' and jsonb_typeof(v) = 'object' then
      r := jsonb_set(r, array[k], public.jsonb_deep_merge(r->k, v));
    else
      r := jsonb_set(r, array[k], v, true);
    end if;
  end loop;
  return r;
end $$;

create or replace function public.doc_merge(p_col text, p_id text, p_patch jsonb) returns jsonb
language plpgsql security invoker set search_path = public as $$
declare r jsonb;
begin
  insert into docs (col, id, data) values (p_col, p_id, p_patch)
  on conflict (col, id) do update set data = jsonb_deep_merge(docs.data, excluded.data), updated_at = now()
  returning data into r;
  return r;
end $$;

-- 6. Accept or decline without logging in. Anyone with the link can reply for a player.
create or replace function public.rsvp(p_event text, p_player text, p_status text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare cur jsonb; r jsonb;
begin
  if p_status not in ('yes', 'no') then raise exception 'Status must be yes or no'; end if;
  if not exists (select 1 from docs where col = 'events' and id = p_event) then raise exception 'Event not found'; end if;
  select data into cur from docs where col = 'players' and id = p_player;
  if cur is null then raise exception 'Player not found'; end if;
  if cur->'rsvp'->p_event->>'s' = p_status then return cur; end if;   -- same answer again keeps their place
  update docs
     set data = jsonb_deep_merge(data, jsonb_build_object('rsvp', jsonb_build_object(p_event,
                  jsonb_build_object('s', p_status, 't', floor(extract(epoch from clock_timestamp()) * 1000)::bigint)))),
         updated_at = now()
   where col = 'players' and id = p_player
  returning data into r;
  return r;
end $$;

revoke all on function public.rsvp(text, text, text) from public;
grant execute on function public.rsvp(text, text, text) to anon, authenticated;
grant execute on function public.doc_merge(text, text, jsonb) to authenticated;
grant execute on function public.is_owner() to anon, authenticated;
grant execute on function public.is_admin() to anon, authenticated;
grant select, insert, update, delete on public.docs to anon, authenticated;

-- 7. Live updates: screens refresh by themselves when something changes.
do $$ begin
  alter publication supabase_realtime add table public.docs;
exception when duplicate_object then null; when undefined_object then null;
end $$;
