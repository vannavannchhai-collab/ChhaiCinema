-- Run this in your Supabase Dashboard -> SQL Editor

-- 1. Create movies table
create table if not exists public.movies (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text default '',
  category text default 'Drama',
  year int default 2026,
  duration text default '1h 30m',
  poster_url text default '',
  video_url text not null,
  views int default 0,
  created_at timestamptz default now()
);

-- 2. Enable Row Level Security & allow public read/write via anon key
alter table public.movies enable row level security;

create policy "Public read movies"
  on public.movies for select
  using (true);

create policy "Public insert movies"
  on public.movies for insert
  with check (true);

create policy "Public update views"
  on public.movies for update
  using (true);

create policy "Public delete movies"
  on public.movies for delete
  using (true);

-- 3. Create public Storage buckets for videos & posters
insert into storage.buckets (id, name, public)
values ('videos', 'videos', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('posters', 'posters', true)
on conflict (id) do nothing;

-- 4. Allow public read & upload to storage buckets
create policy "Public read videos"
  on storage.objects for select
  using (bucket_id in ('videos', 'posters'));

create policy "Public upload videos"
  on storage.objects for insert
  with check (bucket_id in ('videos', 'posters'));
