-- Badel: people can block each other (Google Play requires it for apps with
-- user posts and chats). A block hides the other person's items and chats
-- and stops messages both ways. Safe to run again.

create table if not exists public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

alter table public.blocks enable row level security;
drop policy if exists "see own blocks" on public.blocks;
create policy "see own blocks" on public.blocks for select to authenticated using (blocker_id = auth.uid());
drop policy if exists "add own blocks" on public.blocks;
create policy "add own blocks" on public.blocks for insert to authenticated with check (blocker_id = auth.uid());
drop policy if exists "remove own blocks" on public.blocks;
create policy "remove own blocks" on public.blocks for delete to authenticated using (blocker_id = auth.uid());
grant select, insert, delete on public.blocks to authenticated;

-- No messages between two people when either has blocked the other.
create or replace function public.check_block()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  other uuid;
begin
  select case when c.owner_id = new.sender_id then c.requester_id else c.owner_id end
    into other from public.conversations c where c.id = new.conversation_id;
  if exists (
    select 1 from public.blocks b
    where (b.blocker_id = other and b.blocked_id = new.sender_id)
       or (b.blocker_id = new.sender_id and b.blocked_id = other)
  ) then
    raise exception 'blocked' using errcode = 'P0001';
  end if;
  return new;
end $$;

drop trigger if exists messages_check_block on public.messages;
create trigger messages_check_block before insert on public.messages
  for each row execute function public.check_block();
