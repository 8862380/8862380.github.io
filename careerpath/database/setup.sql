-- CareerPath: private student data schema
-- Run this script in the Supabase SQL Editor for the dedicated CareerPath project.
-- All student-owned rows are protected by Row Level Security (RLS).

create table if not exists public.student_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '同学',
  grade text,
  school text,
  major text,
  city text,
  graduation_year integer,
  strengths text,
  challenges text,
  interests text[] not null default '{}',
  work_style text,
  weekly_hours text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.career_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  goal text not null default '尚未确定职业方向',
  note text,
  current_task integer not null default 0 check (current_task between 0 and 5),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.task_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  task_index integer not null check (task_index between 0 and 5),
  title text not null,
  answer text not null default '',
  status text not null check (status in ('done', 'partial', 'stuck')),
  understanding text,
  problem text,
  created_at timestamptz not null default now()
);

create index if not exists career_plans_user_id_idx on public.career_plans(user_id);
create index if not exists task_records_user_id_created_at_idx on public.task_records(user_id, created_at desc);

alter table public.student_profiles enable row level security;
alter table public.career_plans enable row level security;
alter table public.task_records enable row level security;

drop policy if exists "Students can read own profile" on public.student_profiles;
create policy "Students can read own profile"
  on public.student_profiles for select to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Students can insert own profile" on public.student_profiles;
create policy "Students can insert own profile"
  on public.student_profiles for insert to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "Students can update own profile" on public.student_profiles;
create policy "Students can update own profile"
  on public.student_profiles for update to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Students can read own plans" on public.career_plans;
create policy "Students can read own plans"
  on public.career_plans for select to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Students can insert own plans" on public.career_plans;
create policy "Students can insert own plans"
  on public.career_plans for insert to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "Students can update own plans" on public.career_plans;
create policy "Students can update own plans"
  on public.career_plans for update to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Students can read own task records" on public.task_records;
create policy "Students can read own task records"
  on public.task_records for select to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Students can insert own task records" on public.task_records;
create policy "Students can insert own task records"
  on public.task_records for insert to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "Students can update own task records" on public.task_records;
create policy "Students can update own task records"
  on public.task_records for update to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

grant select, insert, update on public.student_profiles to authenticated;
grant select, insert, update on public.career_plans to authenticated;
grant select, insert, update on public.task_records to authenticated;

-- Create a basic profile row automatically when a new student signs up.
create or replace function public.handle_new_careerpath_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.student_profiles (user_id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', '同学'))
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_careerpath_user_created on auth.users;
create trigger on_careerpath_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_careerpath_user();
