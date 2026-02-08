-- Teacher subject, student class, and per-subject attendance
-- Run in Supabase Dashboard > SQL Editor

-- 1. Add subject_name to profiles (teacher's subject)
alter table public.profiles
  add column if not exists subject_name text;

-- 2. Add class_id to students (student belongs to one class)
alter table public.students
  add column if not exists class_id uuid references public.classes(id) on delete set null;

create index if not exists idx_students_class_id on public.students(class_id);

-- 3. Attendance per subject: one record per (student, class, date, teacher/marked_by)
-- Drop old unique constraint and add new one including marked_by
alter table public.attendance_records
  drop constraint if exists attendance_records_student_id_class_id_date_key;

alter table public.attendance_records
  add constraint attendance_records_student_class_date_marked_by_key
  unique (student_id, class_id, date, marked_by);

-- Index for fetching attendance by class, date, and teacher
create index if not exists idx_attendance_records_class_date_marked_by
  on public.attendance_records(class_id, date, marked_by);
