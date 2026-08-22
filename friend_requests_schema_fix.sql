-- Run this in your Supabase project's SQL Editor (Database > SQL Editor > New query)
-- BUG THIS FIXES: friend requests were only ever stored in the browser's
-- localStorage, never sent to Supabase. Posts already sync through Supabase,
-- but friends/friend requests were pure local state, so a friend's browser
-- had no way to ever see a request sent to them. This creates a shared table
-- and (via the accompanying app code change) makes the app actually write to
-- it and read from it, the same way it already does for posts.

-- 1. Table that stores every friend request / friendship as one row.
--    status = 'pending'  -> request sent by from_name to to_name, not yet answered
--    status = 'accepted' -> from_name and to_name are friends
create table if not exists friend_requests (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  from_name text not null,
  to_name text not null,
  status text not null default 'pending',
  unique (from_name, to_name)
);

-- 2. Row Level Security — same reasoning as posts: no real auth here,
--    people are identified by display name, so the anon key needs full access.
alter table friend_requests enable row level security;

drop policy if exists "public can read friend_requests" on friend_requests;
create policy "public can read friend_requests"
on friend_requests for select
to anon
using (true);

drop policy if exists "public can insert friend_requests" on friend_requests;
create policy "public can insert friend_requests"
on friend_requests for insert
to anon
with check (true);

drop policy if exists "public can update friend_requests" on friend_requests;
create policy "public can update friend_requests"
on friend_requests for update
to anon
using (true)
with check (true);

drop policy if exists "public can delete friend_requests" on friend_requests;
create policy "public can delete friend_requests"
on friend_requests for delete
to anon
using (true);

create index if not exists friend_requests_from_idx on friend_requests(from_name);
create index if not exists friend_requests_to_idx on friend_requests(to_name);

-- 3. Enable realtime so both users' apps update live when a request
--    is sent/accepted/declined (Database > Replication in the dashboard,
--    or run this if your project supports it):
-- alter publication supabase_realtime add table friend_requests;
