-- Badel online database setup (Supabase).
-- Run this once: Supabase dashboard -> SQL Editor -> New query -> paste all -> Run.
-- Safe to run again (it skips things that already exist).

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  name        text not null default '' check (char_length(name) <= 60),
  city        text not null default '' check (char_length(city) <= 40),
  bio         text not null default '' check (char_length(bio) <= 200),
  phone       text not null default '' check (char_length(phone) <= 20),
  avatar_url  text not null default '',
  created_at  timestamptz not null default now()
);

create table if not exists public.items (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null,
  title       text not null check (char_length(title) between 3 and 70),
  description text not null default '' check (char_length(description) <= 1000),
  category    text not null,
  condition   text not null check (condition in ('new', 'like_new', 'good', 'used')),
  city        text not null,
  wants       text not null check (char_length(wants) between 2 and 120),
  images      text[] not null default '{}' check (cardinality(images) <= 6),
  status      text not null default 'active' check (status in ('active', 'exchanged')),
  hidden      boolean not null default false,   -- set by admins for bad posts
  created_at  timestamptz not null default now(),
  constraint items_owner_id_fkey foreign key (owner_id) references public.profiles (id) on delete cascade
);
create index if not exists items_feed_idx on public.items (status, created_at desc) where not hidden;
create index if not exists items_owner_idx on public.items (owner_id);

create table if not exists public.favorites (
  user_id     uuid not null references public.profiles (id) on delete cascade,
  item_id     uuid not null references public.items (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, item_id)
);

create table if not exists public.conversations (
  id            uuid primary key default gen_random_uuid(),
  item_id       uuid not null references public.items (id) on delete cascade,
  owner_id      uuid not null,
  requester_id  uuid not null,
  last_message  text not null default '',
  last_at       timestamptz not null default now(),
  created_at    timestamptz not null default now(),
  constraint conversations_owner_id_fkey foreign key (owner_id) references public.profiles (id) on delete cascade,
  constraint conversations_requester_id_fkey foreign key (requester_id) references public.profiles (id) on delete cascade,
  constraint conversations_unique unique (item_id, requester_id),
  constraint conversations_not_self check (owner_id <> requester_id)
);
create index if not exists conversations_owner_idx on public.conversations (owner_id, last_at desc);
create index if not exists conversations_requester_idx on public.conversations (requester_id, last_at desc);

create table if not exists public.messages (
  id               bigint generated always as identity primary key,
  conversation_id  uuid not null references public.conversations (id) on delete cascade,
  sender_id        uuid not null references public.profiles (id) on delete cascade,
  body             text not null check (char_length(body) between 1 and 2000),
  created_at       timestamptz not null default now(),
  read_at          timestamptz
);
create index if not exists messages_conversation_idx on public.messages (conversation_id, created_at);
create index if not exists messages_unread_idx on public.messages (conversation_id) where read_at is null;

create table if not exists public.reports (
  id           bigint generated always as identity primary key,
  item_id      uuid not null references public.items (id) on delete cascade,
  reporter_id  uuid not null references public.profiles (id) on delete cascade,
  reason       text not null check (char_length(reason) <= 200),
  created_at   timestamptz not null default now(),
  unique (item_id, reporter_id)
);

-- ---------------------------------------------------------------------------
-- Automatic jobs
-- ---------------------------------------------------------------------------

-- New account -> profile row (name and city come from the sign-up form).
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, city)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'name', ''), 60),
    left(coalesce(new.raw_user_meta_data ->> 'city', ''), 40)
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- New message -> update the chat's preview and time.
create or replace function public.handle_new_message()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.conversations
     set last_message = left(new.body, 140), last_at = new.created_at
   where id = new.conversation_id;
  return new;
end $$;

drop trigger if exists on_message_created on public.messages;
create trigger on_message_created
  after insert on public.messages
  for each row execute function public.handle_new_message();

-- Only read_at may change on a message (nobody can rewrite what was said).
create or replace function public.protect_message()
returns trigger language plpgsql as $$
begin
  if new.body <> old.body or new.sender_id <> old.sender_id
     or new.conversation_id <> old.conversation_id or new.created_at <> old.created_at then
    raise exception 'messages can only be marked as read';
  end if;
  return new;
end $$;

drop trigger if exists on_message_update on public.messages;
create trigger on_message_update
  before update on public.messages
  for each row execute function public.protect_message();

-- Owners cannot un-hide their own posts.
create or replace function public.protect_item()
returns trigger language plpgsql as $$
begin
  if new.hidden <> old.hidden and auth.role() <> 'service_role' then
    new.hidden := old.hidden;
  end if;
  new.owner_id := old.owner_id;
  return new;
end $$;

drop trigger if exists on_item_update on public.items;
create trigger on_item_update
  before update on public.items
  for each row execute function public.protect_item();

-- "Delete account" button: removes the person and everything they own.
create or replace function public.delete_account()
returns void language plpgsql security definer set search_path = public as $$
begin
  delete from auth.users where id = auth.uid();
end $$;
revoke all on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;

-- Let the app reach the tables through the API (newer projects don't do this
-- automatically). Row Level Security below still decides what each person sees.
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.items to anon;
grant select, insert, update, delete on
  public.profiles, public.items, public.favorites,
  public.conversations, public.messages, public.reports
  to authenticated;

-- ---------------------------------------------------------------------------
-- Security rules (Row Level Security): who can see and change what
-- ---------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.items enable row level security;
alter table public.favorites enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.reports enable row level security;

-- Profiles: everyone can see; you change only your own.
drop policy if exists "profiles are public" on public.profiles;
create policy "profiles are public" on public.profiles for select using (true);
drop policy if exists "update own profile" on public.profiles;
create policy "update own profile" on public.profiles for update
  using (auth.uid() = id) with check (auth.uid() = id);

-- Items: everyone sees visible items; owners see theirs; owners manage theirs.
drop policy if exists "items are public" on public.items;
create policy "items are public" on public.items for select
  using (not hidden or owner_id = auth.uid());
drop policy if exists "post own items" on public.items;
create policy "post own items" on public.items for insert
  with check (owner_id = auth.uid());
drop policy if exists "edit own items" on public.items;
create policy "edit own items" on public.items for update
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists "delete own items" on public.items;
create policy "delete own items" on public.items for delete
  using (owner_id = auth.uid());

-- Favorites: private to each person.
drop policy if exists "own favorites" on public.favorites;
create policy "own favorites" on public.favorites for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Conversations: only the two people in them.
drop policy if exists "see own chats" on public.conversations;
create policy "see own chats" on public.conversations for select
  using (auth.uid() in (owner_id, requester_id));
drop policy if exists "start chat about an item" on public.conversations;
create policy "start chat about an item" on public.conversations for insert
  with check (
    requester_id = auth.uid()
    and exists (
      select 1 from public.items i
       where i.id = item_id and i.owner_id = conversations.owner_id
         and i.status = 'active' and not i.hidden
    )
  );

-- Messages: only the two people in the chat can read and send.
drop policy if exists "read chat messages" on public.messages;
create policy "read chat messages" on public.messages for select
  using (exists (
    select 1 from public.conversations c
     where c.id = conversation_id and auth.uid() in (c.owner_id, c.requester_id)
  ));
drop policy if exists "send chat messages" on public.messages;
create policy "send chat messages" on public.messages for insert
  with check (
    sender_id = auth.uid()
    and exists (
      select 1 from public.conversations c
       where c.id = conversation_id and auth.uid() in (c.owner_id, c.requester_id)
    )
  );
drop policy if exists "mark messages read" on public.messages;
create policy "mark messages read" on public.messages for update
  using (
    sender_id <> auth.uid()
    and exists (
      select 1 from public.conversations c
       where c.id = conversation_id and auth.uid() in (c.owner_id, c.requester_id)
    )
  );

-- Reports: anyone signed in can report; only admins (dashboard) read them.
drop policy if exists "send reports" on public.reports;
create policy "send reports" on public.reports for insert
  with check (reporter_id = auth.uid());

-- ---------------------------------------------------------------------------
-- Live chat: send new messages to phones instantly
-- ---------------------------------------------------------------------------

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- Photo storage
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('items', 'items', true, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png', 'image/webp', 'image/heic'])
on conflict (id) do nothing;

-- Anyone can view photos; people upload/delete only inside their own folder.
drop policy if exists "badel photos are public" on storage.objects;
create policy "badel photos are public" on storage.objects for select
  using (bucket_id in ('items', 'avatars'));
drop policy if exists "upload own photos" on storage.objects;
create policy "upload own photos" on storage.objects for insert to authenticated
  with check (bucket_id in ('items', 'avatars') and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "replace own photos" on storage.objects;
create policy "replace own photos" on storage.objects for update to authenticated
  using (bucket_id in ('items', 'avatars') and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "delete own photos" on storage.objects;
create policy "delete own photos" on storage.objects for delete to authenticated
  using (bucket_id in ('items', 'avatars') and (storage.foldername(name))[1] = auth.uid()::text);
