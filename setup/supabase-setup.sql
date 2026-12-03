-- Daily Bread Circle: Supabase setup (Version 1.6: scene gallery, plus Bible friends, messages and private groups)
-- Paste this whole file into Supabase > SQL Editor > New query, then click Run.
-- Safe to run more than once: anything already created is replaced, nothing is lost.

-- =========================================================
-- 1. Tables
-- =========================================================

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  photo_url text,
  season text,
  topics text[] default '{}',
  pace int default 10,
  role text not null default 'member' check (role in ('member','moderator','admin')),
  banned boolean not null default false,
  invited_by uuid references public.profiles(id) on delete set null,
  streak int not null default 0,
  best_streak int not null default 0,
  last_active date,
  grace_month text,
  grace_used int not null default 0,
  created_at timestamptz not null default now()
);

-- Status: everyone joins instantly as 'approved'; the admin can still decline (block) someone
alter table public.profiles add column if not exists status text not null default 'approved';
alter table public.profiles alter column status set default 'approved';
do $$ begin
  alter table public.profiles add constraint profiles_status_check check (status in ('pending','approved','declined'));
exception when duplicate_object then null; end $$;
update public.profiles set status = 'approved' where status = 'pending';

create table if not exists public.posts (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  kind text not null default 'reflection',
  caption text check (char_length(caption) <= 500),
  image_url text,
  group_id text,
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists posts_feed_idx on public.posts (group_id, created_at desc);

create table if not exists public.amens (
  post_id bigint not null references public.posts(id) on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.reports (
  id bigint generated always as identity primary key,
  post_id bigint not null references public.posts(id) on delete cascade,
  reporter_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  reason text check (char_length(reason) <= 300),
  resolved boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.group_members (
  group_id text not null,
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.chapter_progress (
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  group_id text not null,
  item text not null,
  done_at timestamptz not null default now(),
  primary key (user_id, group_id, item)
);

create table if not exists public.lesson_completions (
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  day date not null,
  lesson_id int not null,
  score int not null,
  created_at timestamptz not null default now(),
  primary key (user_id, day)
);

create table if not exists public.favourites (
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  ref text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, ref)
);

-- Bibleship: friend requests between members
create table if not exists public.friendships (
  requester uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  addressee uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  primary key (requester, addressee),
  check (requester <> addressee)
);
create index if not exists friendships_addressee_idx on public.friendships (addressee, status);

-- Private messages between Bible friends
create table if not exists public.messages (
  id bigint generated always as identity primary key,
  sender uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  recipient uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index if not exists messages_recipient_idx on public.messages (recipient, read_at);
create index if not exists messages_sender_idx on public.messages (sender, created_at desc);

-- Groups that members create
create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 2 and 60),
  purpose text check (char_length(purpose) <= 300),
  photo_url text,
  owner_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);
create table if not exists public.group_invites (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  invited_by uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

-- Table access for signed-in members (row level security below still limits each row)
grant usage on schema public to authenticated;
grant select, insert on public.profiles to authenticated;
grant select, insert, delete on public.posts to authenticated;
grant select, insert, delete on public.amens to authenticated;
grant select, insert, update on public.reports to authenticated;
grant select, insert, delete on public.group_members to authenticated;
grant select, insert, update, delete on public.chapter_progress to authenticated;
grant select, insert, update, delete on public.lesson_completions to authenticated;
grant select, insert, update, delete on public.favourites to authenticated;
grant select, delete on public.friendships to authenticated;
grant select, insert on public.messages to authenticated;
grant select, delete on public.groups to authenticated;
grant select on public.group_invites to authenticated;
revoke update on public.friendships, public.messages, public.groups from authenticated, anon;
grant update (status, responded_at) on public.friendships to authenticated;
grant update (read_at) on public.messages to authenticated;
grant update (name, purpose, photo_url) on public.groups to authenticated;

-- =========================================================
-- 2. Helper functions
-- =========================================================

create or replace function public.is_mod() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('moderator','admin'));
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

create or replace function public.is_approved() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and status = 'approved');
$$;

create or replace function public.are_friends(a uuid, b uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.friendships
    where status = 'accepted' and ((requester = a and addressee = b) or (requester = b and addressee = a)));
$$;

-- A group made by members (uuid id). The open study groups use short names like 'john21'.
create or replace function public.is_custom_group(gid text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.groups where id::text = gid);
$$;

create or replace function public.is_group_member(gid text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.group_members where group_id = gid and user_id = auth.uid());
$$;

-- =========================================================
-- 3. Row level security
-- =========================================================

alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.amens enable row level security;
alter table public.reports enable row level security;
alter table public.group_members enable row level security;
alter table public.chapter_progress enable row level security;
alter table public.lesson_completions enable row level security;
alter table public.favourites enable row level security;

-- Profiles: members see names and photos; each member creates and edits only their own.
drop policy if exists "profiles are visible to members" on public.profiles;
create policy "profiles are visible to members" on public.profiles
  for select to authenticated using (id = auth.uid() or public.is_approved());
drop policy if exists "members create their own profile" on public.profiles;
create policy "members create their own profile" on public.profiles
  for insert to authenticated
  with check (id = auth.uid() and role = 'member' and banned = false and status = 'approved');
drop policy if exists "members edit their own profile" on public.profiles;
create policy "members edit their own profile" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
-- Members can never change their own role, approval or ban status.
revoke update on public.profiles from authenticated, anon;
grant update (display_name, photo_url, season, topics, pace, streak, best_streak,
              last_active, grace_month, grace_used) on public.profiles to authenticated;

-- Posts: hidden posts are only visible to their author and moderators.
drop policy if exists "visible posts" on public.posts;
create policy "visible posts" on public.posts
  for select to authenticated
  using (public.is_approved() and (hidden = false or user_id = auth.uid() or public.is_mod())
         and (group_id is null or not public.is_custom_group(group_id) or public.is_group_member(group_id) or public.is_mod()));
drop policy if exists "members post as themselves unless banned" on public.posts;
create policy "members post as themselves unless banned" on public.posts
  for insert to authenticated
  with check (
    user_id = auth.uid() and hidden = false and public.is_approved()
    and (group_id is null or not public.is_custom_group(group_id) or public.is_group_member(group_id))
    and not exists (select 1 from public.profiles where id = auth.uid() and banned)
  );
drop policy if exists "authors and moderators delete posts" on public.posts;
create policy "authors and moderators delete posts" on public.posts
  for delete to authenticated using (user_id = auth.uid() or public.is_mod());
revoke update on public.posts from authenticated, anon;

-- Amen
drop policy if exists "amens are visible" on public.amens;
create policy "amens are visible" on public.amens for select to authenticated using (public.is_approved());
drop policy if exists "members say amen as themselves" on public.amens;
create policy "members say amen as themselves" on public.amens for insert to authenticated with check (user_id = auth.uid() and public.is_approved());
drop policy if exists "members remove their amen" on public.amens;
create policy "members remove their amen" on public.amens for delete to authenticated using (user_id = auth.uid());

-- Reports
drop policy if exists "members report as themselves" on public.reports;
create policy "members report as themselves" on public.reports for insert to authenticated with check (reporter_id = auth.uid() and public.is_approved());
drop policy if exists "moderators read reports" on public.reports;
create policy "moderators read reports" on public.reports for select to authenticated using (public.is_mod());
drop policy if exists "moderators resolve reports" on public.reports;
create policy "moderators resolve reports" on public.reports for update to authenticated using (public.is_mod()) with check (public.is_mod());

-- Groups
drop policy if exists "group members are visible" on public.group_members;
create policy "group members are visible" on public.group_members for select to authenticated using (public.is_approved());
drop policy if exists "members join groups" on public.group_members;
create policy "members join groups" on public.group_members for insert to authenticated with check (user_id = auth.uid() and public.is_approved() and not public.is_custom_group(group_id));
drop policy if exists "members leave groups" on public.group_members;
create policy "members leave groups" on public.group_members for delete to authenticated using (user_id = auth.uid());

-- Personal data: only the owner
drop policy if exists "own chapter progress" on public.chapter_progress;
create policy "own chapter progress" on public.chapter_progress for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "own lesson completions" on public.lesson_completions;
create policy "own lesson completions" on public.lesson_completions for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "own favourites" on public.favourites;
create policy "own favourites" on public.favourites for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Bibleship (friends)
alter table public.friendships enable row level security;
drop policy if exists "see my bibleships" on public.friendships;
create policy "see my bibleships" on public.friendships for select to authenticated
  using (requester = auth.uid() or addressee = auth.uid());
drop policy if exists "answer bibleships sent to me" on public.friendships;
create policy "answer bibleships sent to me" on public.friendships for update to authenticated
  using (addressee = auth.uid()) with check (addressee = auth.uid() and status in ('accepted','declined'));
drop policy if exists "end a bibleship" on public.friendships;
create policy "end a bibleship" on public.friendships for delete to authenticated
  using (requester = auth.uid() or addressee = auth.uid());

-- Messages: only between Bible friends
alter table public.messages enable row level security;
drop policy if exists "read my messages" on public.messages;
create policy "read my messages" on public.messages for select to authenticated
  using (sender = auth.uid() or recipient = auth.uid());
drop policy if exists "message my friends" on public.messages;
create policy "message my friends" on public.messages for insert to authenticated
  with check (sender = auth.uid() and public.is_approved() and public.are_friends(sender, recipient)
    and not exists (select 1 from public.profiles where id = auth.uid() and banned));
drop policy if exists "mark my messages read" on public.messages;
create policy "mark my messages read" on public.messages for update to authenticated
  using (recipient = auth.uid()) with check (recipient = auth.uid());

-- Member-made groups: visible to members and people invited
alter table public.groups enable row level security;
drop policy if exists "see my groups" on public.groups;
create policy "see my groups" on public.groups for select to authenticated
  using (public.is_group_member(id::text) or exists (select 1 from public.group_invites i where i.group_id = id and i.user_id = auth.uid()) or public.is_mod());
drop policy if exists "owner edits group" on public.groups;
create policy "owner edits group" on public.groups for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists "owner deletes group" on public.groups;
create policy "owner deletes group" on public.groups for delete to authenticated using (owner_id = auth.uid());

alter table public.group_invites enable row level security;
drop policy if exists "see group invites" on public.group_invites;
create policy "see group invites" on public.group_invites for select to authenticated
  using (user_id = auth.uid() or invited_by = auth.uid() or public.is_group_member(group_id::text));

-- =========================================================
-- 4a. Friends and groups functions
-- =========================================================

-- Send a Bibleship. If they already asked you, this accepts theirs.
create or replace function public.send_bibleship(p_user uuid) returns text
language plpgsql security definer set search_path = public as $$
declare r public.friendships;
begin
  if not public.is_approved() then raise exception 'Your account cannot do this'; end if;
  if p_user = auth.uid() then raise exception 'You cannot send a Bibleship to yourself'; end if;
  select * into r from public.friendships where requester = p_user and addressee = auth.uid();
  if found then
    update public.friendships set status = 'accepted', responded_at = now() where requester = p_user and addressee = auth.uid();
    return 'accepted';
  end if;
  insert into public.friendships (requester, addressee, status) values (auth.uid(), p_user, 'pending')
  on conflict (requester, addressee) do update set status = 'pending', created_at = now(), responded_at = null
    where public.friendships.status = 'declined';
  return 'sent';
end $$;

create or replace function public.create_group(p_name text, p_purpose text, p_photo text) returns uuid
language plpgsql security definer set search_path = public as $$
declare gid uuid;
begin
  if not public.is_approved() then raise exception 'Your account cannot do this'; end if;
  if exists (select 1 from public.profiles where id = auth.uid() and banned) then raise exception 'Your account cannot do this'; end if;
  insert into public.groups (name, purpose, photo_url, owner_id) values (trim(p_name), nullif(trim(p_purpose), ''), p_photo, auth.uid()) returning id into gid;
  insert into public.group_members (group_id, user_id) values (gid::text, auth.uid());
  return gid;
end $$;

-- Invite a Bible friend into a group you belong to
create or replace function public.invite_to_group(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_group_member(p_group::text) then raise exception 'Only group members can invite'; end if;
  if not public.are_friends(auth.uid(), p_user) then raise exception 'You can only invite your Bible friends'; end if;
  if exists (select 1 from public.group_members where group_id = p_group::text and user_id = p_user) then return; end if;
  insert into public.group_invites (group_id, user_id, invited_by, status) values (p_group, p_user, auth.uid(), 'pending')
  on conflict (group_id, user_id) do update set status = 'pending', invited_by = auth.uid(), created_at = now();
end $$;

create or replace function public.respond_group_invite(p_group uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.group_invites set status = case when p_accept then 'accepted' else 'declined' end
  where group_id = p_group and user_id = auth.uid() and status = 'pending';
  if not found then raise exception 'No invitation found'; end if;
  if p_accept then
    insert into public.group_members (group_id, user_id) values (p_group::text, auth.uid()) on conflict do nothing;
  end if;
end $$;

revoke execute on function public.send_bibleship(uuid) from anon, public;
revoke execute on function public.create_group(text, text, text) from anon, public;
revoke execute on function public.invite_to_group(uuid, uuid) from anon, public;
revoke execute on function public.respond_group_invite(uuid, boolean) from anon, public;
grant execute on function public.send_bibleship(uuid) to authenticated;
grant execute on function public.create_group(text, text, text) to authenticated;
grant execute on function public.invite_to_group(uuid, uuid) to authenticated;
grant execute on function public.respond_group_invite(uuid, boolean) to authenticated;

-- =========================================================
-- 4. Moderation and admin functions
-- =========================================================

create or replace function public.set_post_hidden(p_post bigint, p_hidden boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_mod() then raise exception 'Only moderators can do this'; end if;
  update public.posts set hidden = p_hidden where id = p_post;
end $$;

create or replace function public.set_member_banned(p_user uuid, p_banned boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_mod() then raise exception 'Only moderators can do this'; end if;
  update public.profiles set banned = p_banned where id = p_user and role <> 'admin';
end $$;

create or replace function public.set_member_role(p_user uuid, p_role text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'Only the admin can do this'; end if;
  if p_role not in ('member','moderator') then raise exception 'Unknown role'; end if;
  update public.profiles set role = p_role where id = p_user and role <> 'admin';
end $$;

create or replace function public.admin_stats() returns json
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_mod() then raise exception 'Only moderators can do this'; end if;
  return json_build_object(
    'members', (select count(*) from public.profiles where status = 'approved'),
    'pending', (select count(*) from public.profiles where status = 'pending'),
    'active_today', (select count(distinct user_id) from public.lesson_completions where day = current_date),
    'posts', (select count(*) from public.posts),
    'completions', (select count(*) from public.lesson_completions),
    'invited', (select count(*) from public.profiles where invited_by is not null)
  );
end $$;

-- Approval list for the admin (includes email so you know who is asking)
create or replace function public.list_pending()
returns table (id uuid, display_name text, photo_url text, email text, created_at timestamptz, invited_by_name text)
language plpgsql security definer set search_path = public, auth as $$
begin
  if not public.is_admin() then raise exception 'Only the admin can do this'; end if;
  return query
    select p.id, p.display_name, p.photo_url, u.email::text, p.created_at, i.display_name
    from public.profiles p
    join auth.users u on u.id = p.id
    left join public.profiles i on i.id = p.invited_by
    where p.status = 'pending'
    order by p.created_at;
end $$;

create or replace function public.set_member_status(p_user uuid, p_status text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'Only the admin can do this'; end if;
  if p_status not in ('approved','declined','pending') then raise exception 'Unknown status'; end if;
  update public.profiles set status = p_status where id = p_user and role <> 'admin';
end $$;

-- Turns the short code in a shared card's QR code into the inviter's account
create or replace function public.find_inviter(p_code text) returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.profiles
  where p_code ~ '^[0-9a-f]{6,8}$' and left(id::text, length(p_code)) = p_code and status = 'approved'
  limit 1;
$$;

create or replace function public.delete_me() returns void
language plpgsql security definer set search_path = public, auth as $$
begin
  delete from auth.users where id = auth.uid();
end $$;

revoke execute on function public.set_post_hidden(bigint, boolean) from anon, public;
revoke execute on function public.set_member_banned(uuid, boolean) from anon, public;
revoke execute on function public.set_member_role(uuid, text) from anon, public;
revoke execute on function public.admin_stats() from anon, public;
revoke execute on function public.delete_me() from anon, public;
revoke execute on function public.list_pending() from anon, public;
revoke execute on function public.set_member_status(uuid, text) from anon, public;
revoke execute on function public.find_inviter(text) from anon, public;
grant execute on function public.list_pending() to authenticated;
grant execute on function public.set_member_status(uuid, text) to authenticated;
grant execute on function public.find_inviter(text) to authenticated;
grant execute on function public.set_post_hidden(bigint, boolean) to authenticated;
grant execute on function public.set_member_banned(uuid, boolean) to authenticated;
grant execute on function public.set_member_role(uuid, text) to authenticated;
grant execute on function public.admin_stats() to authenticated;
grant execute on function public.delete_me() to authenticated;

-- =========================================================
-- 4b. Scene gallery: background photos for everyone
-- Moderators add photos that appear at once (credited "Daily Bread Photos").
-- Members can suggest photos (credited with their name); a moderator approves them first.
-- =========================================================

create table if not exists public.scenes (
  id bigserial primary key,
  image_url text not null,
  title text not null check (char_length(title) between 1 and 60),
  user_id uuid references public.profiles(id) on delete set null default auth.uid(),
  official boolean not null default false,
  status text not null default 'pending' check (status in ('pending','approved','hidden')),
  featured boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.scenes enable row level security;
revoke all on public.scenes from anon, authenticated;
grant select, insert, delete on public.scenes to authenticated;
grant usage, select on sequence public.scenes_id_seq to authenticated;

drop policy if exists "approved scenes are visible" on public.scenes;
create policy "approved scenes are visible" on public.scenes for select to authenticated
  using (status = 'approved' or user_id = auth.uid() or public.is_mod());
drop policy if exists "add or suggest scenes" on public.scenes;
create policy "add or suggest scenes" on public.scenes for insert to authenticated
  with check (
    user_id = auth.uid()
    and not coalesce((select banned from public.profiles where id = auth.uid()), true)
    and (public.is_mod() or (official = false and status = 'pending' and featured = false))
  );
drop policy if exists "remove scenes" on public.scenes;
create policy "remove scenes" on public.scenes for delete to authenticated
  using (public.is_mod() or (user_id = auth.uid() and status <> 'approved'));

create or replace function public.set_scene(sid bigint, new_status text, make_featured boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_mod() then raise exception 'Only moderators can do this'; end if;
  if new_status not in ('pending','approved','hidden') then raise exception 'Unknown status'; end if;
  if make_featured then update public.scenes set featured = false where featured; end if;
  update public.scenes set status = new_status, featured = make_featured where id = sid;
end $$;
revoke execute on function public.set_scene(bigint, text, boolean) from public, anon;
grant execute on function public.set_scene(bigint, text, boolean) to authenticated;

-- =========================================================
-- 5. Photo and card storage
-- =========================================================

insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true), ('cards', 'cards', true), ('scenes', 'scenes', true)
on conflict (id) do nothing;

drop policy if exists "members upload to their own folder" on storage.objects;
create policy "members upload to their own folder" on storage.objects
  for insert to authenticated
  with check (bucket_id in ('avatars','cards','scenes') and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "members delete their own files" on storage.objects;
create policy "members delete their own files" on storage.objects
  for delete to authenticated
  using (bucket_id in ('avatars','cards','scenes') and (storage.foldername(name))[1] = auth.uid()::text);

-- =========================================================
-- 6. Make yourself admin (run AFTER you sign up in the app)
-- =========================================================
-- update public.profiles set role = 'admin', status = 'approved'
-- where id = (select id from auth.users where email = 'YOUR-EMAIL@example.com');
