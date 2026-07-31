-- Run this once in your Supabase project: Dashboard -> SQL Editor -> New query.
-- Creates the `dishes` table and the `dish-images` storage bucket the app uses.

-- ── Dishes table ──────────────────────────────────────────────────────
create table if not exists public.dishes (
  id text primary key,
  data jsonb not null,
  created_at timestamptz not null default now()
);

alter table public.dishes enable row level security;

-- Everyone (even before logging in) can see the dishes.
create policy "Anyone can read dishes"
  on public.dishes for select
  using (true);

-- Only logged-in users can add / edit / delete dishes.
create policy "Logged-in users can add dishes"
  on public.dishes for insert
  to authenticated
  with check (true);

create policy "Logged-in users can update dishes"
  on public.dishes for update
  to authenticated
  using (true);

create policy "Logged-in users can delete dishes"
  on public.dishes for delete
  to authenticated
  using (true);

-- ── Recommendation events ─────────────────────────────────────────────
-- What the recommender showed, and what the user opened afterwards. The
-- scoring weights in match_engine.dart are guesses; these rows are how you
-- replace them with something measured.
create table if not exists public.recommendation_events (
  id text primary key,
  created_at timestamptz not null default now(),
  user_id uuid references auth.users(id) on delete set null,
  event_type text not null,          -- 'shown' | 'opened'
  data jsonb not null
);

alter table public.recommendation_events enable row level security;

-- Anyone using the app can record events, signed in or not — people search
-- for ulam before they make an account.
create policy "Anyone can record recommendation events"
  on public.recommendation_events for insert
  with check (true);

-- No select policy on purpose. These rows are for tuning the recommender and
-- are read from the SQL editor, which bypasses RLS — the app never reads them
-- back, and one user has no business reading another's.

create index if not exists recommendation_events_created_at_idx
  on public.recommendation_events (created_at desc);

create index if not exists recommendation_events_type_idx
  on public.recommendation_events (event_type);

-- ── Questions worth asking once data comes in ─────────────────────────
--
-- 1. Are people opening the top pick, or scrolling past it? If taps cluster
--    at rank 2-4, the ranking is putting the wrong dish first.
--
--   select (data->>'rank')::int as rank, count(*)
--   from public.recommendation_events
--   where event_type = 'opened'
--   group by rank order by rank;
--
-- 2. Which section do taps come from? Lots of 'nearMiss' taps means
--    match_threshold (40) is set too high and is demoting good dishes.
--
--   select data->>'section' as section, count(*)
--   from public.recommendation_events
--   where event_type = 'opened'
--   group by section order by count(*) desc;
--
-- 3. How often do we have to widen a search? A high rate means either the
--    catalog is too thin or the scoring is too strict.
--
--   select jsonb_array_length(data->'relaxed') > 0 as widened, count(*)
--   from public.recommendation_events
--   where event_type = 'shown'
--   group by widened;
--
-- 4. Dead-end searches — shown something but opened nothing. These are the
--    preference combinations your catalog does not really serve.
--
--   select s.data->'selections' as selections, count(*) as abandoned
--   from public.recommendation_events s
--   where s.event_type = 'shown'
--     and not exists (
--       select 1 from public.recommendation_events o
--       where o.event_type = 'opened'
--         and o.data->>'recommendationId' = s.id
--     )
--   group by selections order by abandoned desc limit 20;

-- ── Delete your own account ───────────────────────────────────────────
-- The app's public key is not allowed to touch auth.users, so Settings ->
-- Delete Account calls this instead. It is security definer (it runs with the
-- function owner's rights) but deletes only the caller's own row, which is
-- what makes that safe.
create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;

  delete from auth.users where id = auth.uid();
end;
$$;

revoke all on function public.delete_own_account() from public, anon;
grant execute on function public.delete_own_account() to authenticated;

-- ── App configuration ─────────────────────────────────────────────────
-- Settings -> Check for Updates reads `latest_version` from here, so shipping
-- a new build is one row edit — no app change needed to announce it.
create table if not exists public.app_config (
  key text primary key,
  value jsonb not null
);

alter table public.app_config enable row level security;

create policy "Anyone can read app config"
  on public.app_config for select
  using (true);

-- No insert / update policy: this is edited from the dashboard only.

insert into public.app_config (key, value)
values (
  'latest_version',
  '{"version": "1.0.0", "notes": "First beta release."}'::jsonb
)
on conflict (key) do nothing;

-- ── User feedback ─────────────────────────────────────────────────────
-- Menu -> Feedback writes one row here per account, and the admin reads them
-- all back. The unique constraint on user_id is what makes "one feedback per
-- user" real — the app checks first, but the database is what enforces it.
create table if not exists public.app_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  user_name text,
  user_email text,
  rating int not null check (rating between 1 and 5),
  comment text not null default '',
  created_at timestamptz not null default now()
);

alter table public.app_feedback enable row level security;

-- Is the caller an admin? Read straight from the signed token, so checking it
-- in a policy costs no extra query.
create or replace function public.is_admin()
returns boolean
language sql
stable
as $$
  select coalesce(auth.jwt() -> 'user_metadata' ->> 'role', '') = 'admin';
$$;

-- Dropped first so this file can be re-run without "policy already exists".
drop policy if exists "Users can send their own feedback" on public.app_feedback;
create policy "Users can send their own feedback"
  on public.app_feedback for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "Users can read their own feedback" on public.app_feedback;
create policy "Users can read their own feedback"
  on public.app_feedback for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "Admins can read all feedback" on public.app_feedback;
create policy "Admins can read all feedback"
  on public.app_feedback for select
  to authenticated
  using (public.is_admin());

drop policy if exists "Admins can delete feedback" on public.app_feedback;
create policy "Admins can delete feedback"
  on public.app_feedback for delete
  to authenticated
  using (public.is_admin());

create index if not exists app_feedback_created_at_idx
  on public.app_feedback (created_at desc);

-- Live updates: the admin's unread dot and the "new feedback" popup listen for
-- inserts on this table. Realtime still honours the policies above, so only an
-- admin session is ever told about someone else's row.
do $$
begin
  alter publication supabase_realtime add table public.app_feedback;
exception
  when duplicate_object then null;
end
$$;

-- ── Bug reports ───────────────────────────────────────────────────────
-- Help & FAQ -> Report a Bug writes here, and the admin reads them all back.
-- Unlike feedback there is no one-per-account rule: someone who runs into
-- three bugs should be able to report three bugs. `status` is the only column
-- the admin edits, which is how a report gets closed.
create table if not exists public.bug_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  user_name text,
  user_email text,
  category text not null default 'Something else',
  description text not null check (length(trim(description)) > 0),
  steps text not null default '',
  device text not null default 'Unknown',
  app_version text not null default '',
  status text not null default 'new' check (status in ('new', 'resolved')),
  created_at timestamptz not null default now()
);

alter table public.bug_reports enable row level security;

-- Dropped first so this file can be re-run without "policy already exists".
drop policy if exists "Users can send their own bug reports" on public.bug_reports;
create policy "Users can send their own bug reports"
  on public.bug_reports for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "Users can read their own bug reports" on public.bug_reports;
create policy "Users can read their own bug reports"
  on public.bug_reports for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "Admins can read all bug reports" on public.bug_reports;
create policy "Admins can read all bug reports"
  on public.bug_reports for select
  to authenticated
  using (public.is_admin());

-- Only the status moves, and only an admin moves it. The report itself stays
-- exactly as the user wrote it.
drop policy if exists "Admins can update bug reports" on public.bug_reports;
create policy "Admins can update bug reports"
  on public.bug_reports for update
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "Admins can delete bug reports" on public.bug_reports;
create policy "Admins can delete bug reports"
  on public.bug_reports for delete
  to authenticated
  using (public.is_admin());

create index if not exists bug_reports_created_at_idx
  on public.bug_reports (created_at desc);

create index if not exists bug_reports_status_idx
  on public.bug_reports (status);

-- Live updates: the admin's unread badge listens for inserts on this table.
do $$
begin
  alter publication supabase_realtime add table public.bug_reports;
exception
  when duplicate_object then null;
end
$$;

-- ── Favorites ─────────────────────────────────────────────────────────
-- The heart on a dish. One row per (account, dish), so favorites follow the
-- user to any device they sign in on.
--
-- `dish_id` is text rather than a foreign key to `dishes`: a favorited variant
-- is saved as `parentId#variantId`, and variants live inside their parent's
-- JSON rather than in a table of their own. A favorite whose dish was deleted
-- is simply skipped by the app when it reads the list back.
create table if not exists public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  dish_id text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, dish_id)
);

alter table public.favorites enable row level security;

-- Favorites are private: every policy here is "your own rows, and only those".
drop policy if exists "Users can read their own favorites" on public.favorites;
create policy "Users can read their own favorites"
  on public.favorites for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "Users can add their own favorites" on public.favorites;
create policy "Users can add their own favorites"
  on public.favorites for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "Users can remove their own favorites" on public.favorites;
create policy "Users can remove their own favorites"
  on public.favorites for delete
  to authenticated
  using (user_id = auth.uid());

create index if not exists favorites_user_created_at_idx
  on public.favorites (user_id, created_at desc);

-- ── Storage bucket for dish photos ────────────────────────────────────
-- Also holds profile photos under `avatars/` — same policies apply.
insert into storage.buckets (id, name, public)
values ('dish-images', 'dish-images', true)
on conflict (id) do nothing;

create policy "Anyone can view dish images"
  on storage.objects for select
  using (bucket_id = 'dish-images');

create policy "Logged-in users can upload dish images"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'dish-images');

-- ── Home screen banners ───────────────────────────────────────────────
-- The images that scroll across the top of the Home tab. Menu -> Home Banners
-- (admins only) uploads them into the `dish-images` bucket under `banners/`
-- and keeps one row here per image.
--
-- The banner's height and its 10s timing are fixed in the app; only the
-- photos are set here.
--
-- `sort_order` is what the drag-to-reorder list writes back, renumbered 0..n-1
-- on every reorder so gaps left by a delete never accumulate. `active` hides a
-- banner without deleting it, which is how a seasonal image is parked.
--
-- `offset_x` / `offset_y` are Alignment coordinates in -1..1: a photo is
-- almost never the shape of the banner, so most of it is cropped away, and
-- these two say which part survives. They are what the admin sets by dragging
-- the photo in the position editor.
create table if not exists public.home_banners (
  id uuid primary key default gen_random_uuid(),
  image_url text not null,
  sort_order int not null default 0,
  active boolean not null default true,
  offset_x double precision not null default 0,
  offset_y double precision not null default 0,
  created_at timestamptz not null default now()
);

-- Brings a table created by an earlier version of this file up to date. The
-- first draft of the banner editor offered fit / alignment dropdowns instead
-- of a drag; these lines are no-ops on a table that never had them.
alter table public.home_banners
  add column if not exists offset_x double precision not null default 0;
alter table public.home_banners
  add column if not exists offset_y double precision not null default 0;
alter table public.home_banners drop column if exists fit;
alter table public.home_banners drop column if exists alignment;

alter table public.home_banners enable row level security;

-- Everyone, signed in or not, sees the banners — the Home tab is the first
-- thing the app opens on.
drop policy if exists "Anyone can read home banners" on public.home_banners;
create policy "Anyone can read home banners"
  on public.home_banners for select
  using (true);

-- Writing is admin-only. This is what actually enforces it; the check in the
-- app only decides whether the menu row is offered.
drop policy if exists "Admins can add home banners" on public.home_banners;
create policy "Admins can add home banners"
  on public.home_banners for insert
  to authenticated
  with check (public.is_admin());

drop policy if exists "Admins can update home banners" on public.home_banners;
create policy "Admins can update home banners"
  on public.home_banners for update
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "Admins can delete home banners" on public.home_banners;
create policy "Admins can delete home banners"
  on public.home_banners for delete
  to authenticated
  using (public.is_admin());

create index if not exists home_banners_sort_idx
  on public.home_banners (sort_order, created_at);

-- Cleanup, again for a database set up by the earlier draft: the banner size
-- and timing are fixed in the app, so nothing reads this row and nothing in
-- the app writes to app_config any more. It stays dashboard-only, as it was.
delete from public.app_config where key = 'banner_settings';
drop policy if exists "Admins can add app config" on public.app_config;
drop policy if exists "Admins can update app config" on public.app_config;
