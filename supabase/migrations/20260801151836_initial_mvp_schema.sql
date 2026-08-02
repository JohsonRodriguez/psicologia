-- Bienestar Estudiantil — primer incremento.
-- Instalación mono-colegio: Lord Byron School.

create extension if not exists pgcrypto;
create schema if not exists private;

create type public.app_role as enum ('psychologist','psychology_coordinator','teacher','guardian','director','school_admin','technical_admin');
create type public.referral_status as enum ('submitted','under_review','information_requested','under_assessment','converted_to_case','guided','closed');
create type public.priority_level as enum ('low','medium','high');
create type public.case_status as enum ('open','assessment','intervention','follow_up','closed');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete restrict,
  display_name text not null check (length(display_name) between 2 and 160),
  email text not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_roles (
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.app_role not null,
  valid_from timestamptz not null default now(),
  valid_until timestamptz,
  granted_by uuid references public.profiles(id),
  primary key (user_id, role),
  check (valid_until is null or valid_until > valid_from)
);

create table public.academic_years (
  id uuid primary key default gen_random_uuid(),
  year integer not null unique check (year between 2020 and 2100),
  starts_on date not null,
  ends_on date not null,
  active boolean not null default false,
  closed_at timestamptz,
  check (ends_on > starts_on)
);

create unique index only_one_active_academic_year on public.academic_years (active) where active;

create table public.students (
  id uuid primary key default gen_random_uuid(),
  permanent_code text not null unique,
  first_name text not null,
  last_name text not null,
  birth_date date,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.enrollments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete restrict,
  academic_year_id uuid not null references public.academic_years(id) on delete restrict,
  education_level text not null,
  grade text not null,
  section text not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (student_id, academic_year_id)
);

create table public.teacher_assignments (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  academic_year_id uuid not null references public.academic_years(id) on delete restrict,
  education_level text not null,
  grade text not null,
  section text not null,
  valid_from timestamptz not null default now(),
  valid_until timestamptz,
  check (valid_until is null or valid_until > valid_from)
);

create table public.psychologist_scope_assignments (
  id uuid primary key default gen_random_uuid(),
  psychologist_id uuid not null references public.profiles(id) on delete cascade,
  academic_year_id uuid references public.academic_years(id) on delete restrict,
  education_level text,
  grade text,
  section text,
  student_id uuid references public.students(id) on delete cascade,
  valid_from timestamptz not null default now(),
  valid_until timestamptz,
  granted_by uuid not null references public.profiles(id),
  check (valid_until is null or valid_until > valid_from),
  check (academic_year_id is not null or student_id is not null)
);

create table public.referrals (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete restrict,
  enrollment_id uuid not null references public.enrollments(id) on delete restrict,
  created_by uuid not null references public.profiles(id),
  observed_reason text not null check (length(observed_reason) between 20 and 2000),
  frequency text not null,
  observed_impact text not null,
  previous_actions text,
  priority public.priority_level not null default 'medium',
  status public.referral_status not null default 'submitted',
  submitted_at timestamptz not null default now(),
  closed_at timestamptz,
  closure_reason text,
  updated_at timestamptz not null default now()
);

create table public.cases (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete restrict,
  source_referral_id uuid unique references public.referrals(id) on delete restrict,
  opened_by uuid not null references public.profiles(id),
  opening_reason text not null check (length(opening_reason) between 20 and 1000),
  priority public.priority_level not null default 'medium',
  status public.case_status not null default 'open',
  opened_at timestamptz not null default now(),
  closed_at timestamptz,
  closure_reason text,
  updated_at timestamptz not null default now()
);

create table public.case_assignments (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.cases(id) on delete cascade,
  psychologist_id uuid not null references public.profiles(id) on delete restrict,
  responsibility text not null default 'member' check (responsibility in ('primary','member','supervisor')),
  valid_from timestamptz not null default now(),
  valid_until timestamptz,
  assigned_by uuid not null references public.profiles(id),
  check (valid_until is null or valid_until > valid_from)
);

create unique index one_active_primary_per_case on public.case_assignments(case_id) where responsibility = 'primary' and valid_until is null;

create table public.session_records (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.cases(id) on delete restrict,
  enrollment_id uuid not null references public.enrollments(id) on delete restrict,
  professional_id uuid not null references public.profiles(id),
  occurred_at timestamptz not null,
  session_type text not null,
  confidential_summary text not null check (length(confidential_summary) between 20 and 10000),
  next_step text,
  finalized_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.audit_events (
  id bigint generated always as identity primary key,
  occurred_at timestamptz not null default now(),
  actor_id uuid references public.profiles(id),
  action text not null,
  resource_type text not null,
  resource_id uuid,
  student_id uuid references public.students(id),
  case_id uuid references public.cases(id),
  result text not null check (result in ('allowed','denied','error')),
  reason text,
  metadata jsonb not null default '{}'::jsonb
);

create index enrollments_scope_idx on public.enrollments(academic_year_id, education_level, grade, section, student_id);
create index teacher_assignments_scope_idx on public.teacher_assignments(teacher_id, academic_year_id, education_level, grade, section);
create index psychology_scope_idx on public.psychologist_scope_assignments(psychologist_id, academic_year_id, education_level, grade, section, student_id);
create index referrals_student_status_idx on public.referrals(student_id, status);
create index cases_student_status_idx on public.cases(student_id, status);
create index case_assignments_active_idx on public.case_assignments(case_id, psychologist_id, valid_until);
create index sessions_case_date_idx on public.session_records(case_id, occurred_at desc);
create index audit_resource_idx on public.audit_events(resource_type, resource_id, occurred_at desc);

-- Helpers privados. Todos derivan la identidad desde auth.uid(); no aceptan un usuario arbitrario.
create or replace function private.has_role(required_role public.app_role)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.user_roles ur
    join public.profiles p on p.id = ur.user_id and p.active
    where ur.user_id = (select auth.uid()) and ur.role = required_role
      and ur.valid_from <= now() and (ur.valid_until is null or ur.valid_until > now())
  );
$$;

create or replace function private.teacher_can_access_student(target_student uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null and exists (
    select 1 from public.enrollments e
    join public.teacher_assignments ta on ta.academic_year_id = e.academic_year_id
      and ta.education_level = e.education_level and ta.grade = e.grade and ta.section = e.section
    where e.student_id = target_student and e.active and ta.teacher_id = (select auth.uid())
      and ta.valid_from <= now() and (ta.valid_until is null or ta.valid_until > now())
  );
$$;

create or replace function private.psychologist_has_academic_scope(target_student uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null and exists (
    select 1 from public.psychologist_scope_assignments psa
    left join public.enrollments e on e.student_id = target_student and e.active
    where psa.psychologist_id = (select auth.uid())
      and psa.valid_from <= now() and (psa.valid_until is null or psa.valid_until > now())
      and (psa.student_id = target_student or (
        psa.academic_year_id = e.academic_year_id
        and (psa.education_level is null or psa.education_level = e.education_level)
        and (psa.grade is null or psa.grade = e.grade)
        and (psa.section is null or psa.section = e.section)
      ))
  );
$$;

create or replace function private.psychologist_assigned_to_case(target_case uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null and exists (
    select 1 from public.case_assignments ca
    where ca.case_id = target_case and ca.psychologist_id = (select auth.uid())
      and ca.valid_from <= now() and (ca.valid_until is null or ca.valid_until > now())
  );
$$;

revoke all on schema private from public;
grant usage on schema private to authenticated;
revoke all on all functions in schema private from public;
grant execute on function private.has_role(public.app_role) to authenticated;
grant execute on function private.teacher_can_access_student(uuid) to authenticated;
grant execute on function private.psychologist_has_academic_scope(uuid) to authenticated;
grant execute on function private.psychologist_assigned_to_case(uuid) to authenticated;

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.academic_years enable row level security;
alter table public.students enable row level security;
alter table public.enrollments enable row level security;
alter table public.teacher_assignments enable row level security;
alter table public.psychologist_scope_assignments enable row level security;
alter table public.referrals enable row level security;
alter table public.cases enable row level security;
alter table public.case_assignments enable row level security;
alter table public.session_records enable row level security;
alter table public.audit_events enable row level security;

create policy profiles_read_self on public.profiles for select to authenticated using (id = (select auth.uid()));
create policy years_read_authenticated on public.academic_years for select to authenticated using (true);

create policy students_read_authorized on public.students for select to authenticated using (
  private.teacher_can_access_student(id) or private.psychologist_has_academic_scope(id)
  or private.has_role('school_admin')
);
create policy enrollments_read_authorized on public.enrollments for select to authenticated using (
  private.teacher_can_access_student(student_id) or private.psychologist_has_academic_scope(student_id)
  or private.has_role('school_admin')
);

create policy referrals_read_authorized on public.referrals for select to authenticated using (
  (created_by = (select auth.uid()) and private.teacher_can_access_student(student_id))
  or private.psychologist_has_academic_scope(student_id)
);
create policy referrals_insert_teacher on public.referrals for insert to authenticated with check (
  created_by = (select auth.uid()) and private.has_role('teacher') and private.teacher_can_access_student(student_id)
);
create policy referrals_update_psychology on public.referrals for update to authenticated
  using (private.psychologist_has_academic_scope(student_id))
  with check (private.psychologist_has_academic_scope(student_id));

create policy cases_read_clinical_assignment on public.cases for select to authenticated using (
  private.psychologist_assigned_to_case(id)
);
create policy cases_insert_psychology on public.cases for insert to authenticated with check (
  opened_by = (select auth.uid()) and private.has_role('psychologist') and private.psychologist_has_academic_scope(student_id)
);
create policy cases_update_assignment on public.cases for update to authenticated
  using (private.psychologist_assigned_to_case(id))
  with check (private.psychologist_assigned_to_case(id));

create policy case_assignments_read_members on public.case_assignments for select to authenticated using (
  private.psychologist_assigned_to_case(case_id)
);
create policy sessions_read_assignment on public.session_records for select to authenticated using (
  private.psychologist_assigned_to_case(case_id)
);
create policy sessions_insert_assignment on public.session_records for insert to authenticated with check (
  professional_id = (select auth.uid()) and private.psychologist_assigned_to_case(case_id)
);
create policy sessions_update_author on public.session_records for update to authenticated
  using (professional_id = (select auth.uid()) and finalized_at is null and private.psychologist_assigned_to_case(case_id))
  with check (professional_id = (select auth.uid()) and private.psychologist_assigned_to_case(case_id));

create policy audit_read_coordinator on public.audit_events for select to authenticated using (
  actor_id = (select auth.uid()) or private.has_role('psychology_coordinator')
);

-- No se conceden INSERT/UPDATE/DELETE directos sobre audit_events al cliente.
-- Los servicios verificados escribirán auditoría dentro de la misma transacción sensible.
grant select on public.profiles, public.academic_years, public.students, public.enrollments,
  public.referrals, public.cases, public.case_assignments, public.session_records, public.audit_events to authenticated;
grant insert on public.referrals, public.cases, public.session_records to authenticated;
grant update on public.referrals, public.cases, public.session_records to authenticated;
