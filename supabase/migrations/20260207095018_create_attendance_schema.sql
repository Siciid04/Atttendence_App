-- Attendance app schema for Supabase
-- Run this migration in Supabase Dashboard > SQL Editor, or via supabase db push

-- Enable UUID extension if not already
create extension if not exists "uuid-ossp";

-- Profiles (extends auth.users for app display)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  full_name text,
  role text default 'teacher',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Classes
create table if not exists public.classes (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  description text,
  teacher_id uuid not null references auth.users(id) on delete cascade,
  schedule text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Students
create table if not exists public.students (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  email text,
  student_id text not null,
  phone text,
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Attendance records
create table if not exists public.attendance_records (
  id uuid primary key default uuid_generate_v4(),
  student_id uuid not null references public.students(id) on delete cascade,
  class_id uuid not null references public.classes(id) on delete cascade,
  date date not null,
  status text not null check (status in ('present', 'absent', 'late', 'excused')),
  notes text,
  marked_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(student_id, class_id, date)
);

-- Indexes for common queries
create index if not exists idx_classes_teacher_id on public.classes(teacher_id);
create index if not exists idx_students_created_by on public.students(created_by);
create index if not exists idx_attendance_records_class_date on public.attendance_records(class_id, date);
create index if not exists idx_attendance_records_student_id on public.attendance_records(student_id);

-- Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.classes enable row level security;
alter table public.students enable row level security;
alter table public.attendance_records enable row level security;

-- Policies: authenticated users can manage their own data
create policy "Users can view all profiles"
  on public.profiles for select to authenticated using (true);

create policy "Users can update own profile"
  on public.profiles for update to authenticated using (auth.uid() = id);

create policy "Users can insert own profile"
  on public.profiles for insert to authenticated with check (auth.uid() = id);

-- Classes: teachers can do everything on their classes
create policy "Users can view classes"
  on public.classes for select to authenticated using (true);

create policy "Users can insert classes"
  on public.classes for insert to authenticated with check (auth.uid() = teacher_id);

create policy "Users can update own classes"
  on public.classes for update to authenticated using (auth.uid() = teacher_id);

create policy "Users can delete own classes"
  on public.classes for delete to authenticated using (auth.uid() = teacher_id);

-- Students: users can manage students they created
create policy "Users can view students"
  on public.students for select to authenticated using (true);

create policy "Users can insert students"
  on public.students for insert to authenticated with check (auth.uid() = created_by);

create policy "Users can update students"
  on public.students for update to authenticated using (true);

create policy "Users can delete students"
  on public.students for delete to authenticated using (true);

-- Attendance records
create policy "Users can view attendance records"
  on public.attendance_records for select to authenticated using (true);

create policy "Users can insert attendance records"
  on public.attendance_records for insert to authenticated with check (auth.uid() = marked_by);

create policy "Users can update attendance records"
  on public.attendance_records for update to authenticated using (auth.uid() = marked_by);

create policy "Users can delete attendance records"
  on public.attendance_records for delete to authenticated using (true);

-- Trigger to create profile on signup (optional)
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name, role)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', new.email),
    coalesce(new.raw_user_meta_data->>'role', 'teacher')
  );
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- Trigger to keep updated_at in sync
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger set_profiles_updated_at before update on public.profiles
  for each row execute procedure public.set_updated_at();
create trigger set_classes_updated_at before update on public.classes
  for each row execute procedure public.set_updated_at();
create trigger set_students_updated_at before update on public.students
  for each row execute procedure public.set_updated_at();
create trigger set_attendance_records_updated_at before update on public.attendance_records
  for each row execute procedure public.set_updated_at();
