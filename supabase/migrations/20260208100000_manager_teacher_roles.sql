-- Manager vs Teacher roles: shared students/classes, manager-only CRUD, teacher-only attendance
-- Run in Supabase Dashboard > SQL Editor

-- 1. Update handle_new_user to include subject_name and role from metadata
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name, role, subject_name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', new.email),
    coalesce(new.raw_user_meta_data->>'role', 'teacher'),
    new.raw_user_meta_data->>'subject_name'
  );
  return new;
end;
$$ language plpgsql security definer;

-- 2. Helper: check if current user is manager
create or replace function public.is_manager()
returns boolean as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'manager'
  );
$$ language sql security definer stable;

-- 3. Drop old policies
drop policy if exists "Users can insert classes" on public.classes;
drop policy if exists "Users can update own classes" on public.classes;
drop policy if exists "Users can delete own classes" on public.classes;

drop policy if exists "Users can insert students" on public.students;
drop policy if exists "Users can update students" on public.students;
drop policy if exists "Users can delete students" on public.students;

drop policy if exists "Users can update own profile" on public.profiles;

-- 4. Classes: SELECT all, INSERT/UPDATE/DELETE only manager
create policy "Anyone can view classes"
  on public.classes for select to authenticated using (true);

create policy "Manager can insert classes"
  on public.classes for insert to authenticated
  with check (public.is_manager());

create policy "Manager can update classes"
  on public.classes for update to authenticated
  using (public.is_manager());

create policy "Manager can delete classes"
  on public.classes for delete to authenticated
  using (public.is_manager());

-- 5. Students: SELECT all, INSERT/UPDATE/DELETE only manager
create policy "Anyone can view students"
  on public.students for select to authenticated using (true);

create policy "Manager can insert students"
  on public.students for insert to authenticated
  with check (public.is_manager());

create policy "Manager can update students"
  on public.students for update to authenticated
  using (public.is_manager());

create policy "Manager can delete students"
  on public.students for delete to authenticated
  using (public.is_manager());

-- 6. Profiles: own update, manager can update any (for teacher management)
create policy "Users can update own profile"
  on public.profiles for update to authenticated
  using (auth.uid() = id);

create policy "Manager can update any profile"
  on public.profiles for update to authenticated
  using (public.is_manager());

-- 7. Attendance: teachers insert/update their own (marked_by), manager can view all
-- Existing policies already allow: select all, insert/update by marked_by
-- No change needed for attendance RLS
