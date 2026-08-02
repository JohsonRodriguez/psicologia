create table public.education_levels(
 id uuid primary key default gen_random_uuid(), name text not null unique check(length(name) between 2 and 80),
 sort_order smallint not null default 0, active boolean not null default true, created_at timestamptz not null default now()
);
create table public.grades(
 id uuid primary key default gen_random_uuid(), education_level_id uuid not null references public.education_levels(id) on delete restrict,
 name text not null check(length(name) between 1 and 80), sort_order smallint not null default 0, active boolean not null default true,
 created_at timestamptz not null default now(), unique(education_level_id,name)
);
create table public.sections(
 id uuid primary key default gen_random_uuid(), grade_id uuid not null references public.grades(id) on delete restrict,
 name text not null check(length(name) between 1 and 40), active boolean not null default true,
 created_at timestamptz not null default now(), unique(grade_id,name)
);
create table public.academic_year_events(
 id bigint generated always as identity primary key, academic_year_id uuid not null references public.academic_years(id) on delete restrict,
 event_type text not null check(event_type in('created','activated','closed','historical_correction')),
 actor_id uuid not null references public.profiles(id), reason text not null check(length(reason) between 10 and 1000),
 metadata jsonb not null default '{}', occurred_at timestamptz not null default now()
);
alter table public.education_levels enable row level security; alter table public.grades enable row level security;
alter table public.sections enable row level security; alter table public.academic_year_events enable row level security;
create policy levels_admin_read on public.education_levels for select to authenticated using(private.has_role('school_admin'));
create policy grades_admin_read on public.grades for select to authenticated using(private.has_role('school_admin'));
create policy sections_admin_read on public.sections for select to authenticated using(private.has_role('school_admin'));
create policy academic_events_admin_read on public.academic_year_events for select to authenticated using(private.has_role('school_admin'));
create policy levels_active_session on public.education_levels as restrictive for all to authenticated using(private.current_session_is_active()) with check(private.current_session_is_active());
create policy grades_active_session on public.grades as restrictive for all to authenticated using(private.current_session_is_active()) with check(private.current_session_is_active());
create policy sections_active_session on public.sections as restrictive for all to authenticated using(private.current_session_is_active()) with check(private.current_session_is_active());
create policy academic_events_active_session on public.academic_year_events as restrictive for all to authenticated using(private.current_session_is_active()) with check(private.current_session_is_active());
grant select on public.education_levels,public.grades,public.sections,public.academic_year_events to authenticated;

insert into public.education_levels(name,sort_order) values('Inicial',1),('Primaria',2),('Secundaria',3) on conflict(name) do nothing;
insert into public.grades(education_level_id,name,sort_order)
select l.id,v.name,v.ord from public.education_levels l cross join(values
 ('Inicial','3 años',1),('Inicial','4 años',2),('Inicial','5 años',3),
 ('Primaria','1.º',1),('Primaria','2.º',2),('Primaria','3.º',3),('Primaria','4.º',4),('Primaria','5.º',5),('Primaria','6.º',6),
 ('Secundaria','1.º',1),('Secundaria','2.º',2),('Secundaria','3.º',3),('Secundaria','4.º',4),('Secundaria','5.º',5)
)as v(level_name,name,ord) where l.name=v.level_name on conflict(education_level_id,name) do nothing;
insert into public.sections(grade_id,name)
select g.id,s.name from public.grades g cross join(values('A'),('B'),('C'),('D'))as s(name) on conflict(grade_id,name) do nothing;

create or replace function private.valid_academic_group(level_name text,grade_name text,section_name text)
returns boolean language sql stable security definer set search_path = '' as $$
 select exists(select 1 from public.education_levels l join public.grades g on g.education_level_id=l.id join public.sections s on s.grade_id=g.id
 where l.active and g.active and s.active and l.name=trim(level_name) and g.name=trim(grade_name) and s.name=upper(trim(section_name)));
$$;
revoke all on function private.valid_academic_group(text,text,text) from public;
grant execute on function private.valid_academic_group(text,text,text) to authenticated;

create or replace function public.admin_upsert_academic_structure(level_name text,grade_name text,section_name text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare level_id uuid; grade_id uuid; section_id uuid;
begin
 if not private.has_role('school_admin') then raise exception 'Acceso administrativo requerido'; end if;
 if length(trim(level_name)) not between 2 and 80 or length(trim(grade_name)) not between 1 and 80 or length(trim(section_name)) not between 1 and 40 then raise exception 'Estructura inválida'; end if;
 insert into public.education_levels(name) values(trim(level_name)) on conflict(name) do update set active=true returning id into level_id;
 insert into public.grades(education_level_id,name) values(level_id,trim(grade_name)) on conflict(education_level_id,name) do update set active=true returning id into grade_id;
 insert into public.sections(grade_id,name) values(grade_id,upper(trim(section_name))) on conflict(grade_id,name) do update set active=true returning id into section_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,result,metadata) values((select auth.uid()),'academic_structure.upserted','section',section_id,'allowed',jsonb_build_object('level',trim(level_name),'grade',trim(grade_name),'section',upper(trim(section_name))));
 return section_id;
end; $$;

create or replace function public.admin_create_academic_year(year_value integer,starts_on date,ends_on date,activate boolean,reason text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare new_id uuid;
begin
 if not private.has_role('school_admin') or year_value not between 2020 and 2100 or ends_on<=starts_on or length(trim(reason))<10 then raise exception 'Datos del año inválidos'; end if;
 if activate and exists(select 1 from public.academic_years where active) then raise exception 'Cierre primero el año activo'; end if;
 insert into public.academic_years(year,starts_on,ends_on,active) values(year_value,starts_on,ends_on,activate) returning id into new_id;
 insert into public.academic_year_events(academic_year_id,event_type,actor_id,reason,metadata) values(new_id,case when activate then'activated'else'created'end,(select auth.uid()),trim(reason),jsonb_build_object('year',year_value));
 insert into public.audit_events(actor_id,action,resource_type,resource_id,result,reason,metadata) values((select auth.uid()),'academic_year.created','academic_year',new_id,'allowed',trim(reason),jsonb_build_object('year',year_value,'active',activate));
 return new_id;
end; $$;

create or replace function public.admin_close_academic_year(target_year uuid,reason text,confirmation text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare actor uuid=(select auth.uid()); closed_year integer; enrollment_count integer; affected uuid; revoked_count integer; total_sessions integer=0;
begin
 if not private.has_role('school_admin') or length(trim(reason))<20 or confirmation<>'CERRAR AÑO' then raise exception 'Confirmación o motivo inválido'; end if;
 select year into closed_year from public.academic_years where id=target_year and active for update;
 if closed_year is null then raise exception 'Año activo no encontrado'; end if;
 update public.academic_years set active=false,closed_at=now() where id=target_year;
 update public.enrollments set active=false where academic_year_id=target_year and active; get diagnostics enrollment_count=row_count;
 for affected in select distinct user_id from(
  select teacher_id user_id from public.teacher_assignments where academic_year_id=target_year and valid_until is null
  union select psychologist_id from public.psychologist_scope_assignments where academic_year_id=target_year and valid_until is null
 )q loop
  delete from auth.sessions where user_id=affected; get diagnostics revoked_count=row_count; total_sessions=total_sessions+revoked_count;
  insert into public.session_revocations(target_user_id,actor_id,reason,trigger_type,sessions_revoked) values(affected,actor,'Cierre del año académico '||closed_year||': '||trim(reason),'assignment_removed',revoked_count);
 end loop;
 update public.teacher_assignments set valid_until=now() where academic_year_id=target_year and valid_until is null;
 update public.psychologist_scope_assignments set valid_until=now() where academic_year_id=target_year and valid_until is null;
 insert into public.academic_year_events(academic_year_id,event_type,actor_id,reason,metadata) values(target_year,'closed',actor,trim(reason),jsonb_build_object('enrollments_closed',enrollment_count,'sessions_revoked',total_sessions,'clinical_cases_unchanged',true));
 insert into public.audit_events(actor_id,action,resource_type,resource_id,result,reason,metadata) values(actor,'academic_year.closed','academic_year',target_year,'allowed',trim(reason),jsonb_build_object('year',closed_year,'enrollments_closed',enrollment_count,'sessions_revoked',total_sessions,'clinical_cases_unchanged',true));
 return jsonb_build_object('year',closed_year,'enrollmentsClosed',enrollment_count,'sessionsRevoked',total_sessions,'clinicalCasesChanged',0);
end; $$;

create or replace function public.admin_create_student(permanent_code text,first_name text,last_name text,birth_date date,education_level text,grade text,section text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare sid uuid;year_id uuid;
begin
 if not private.has_role('school_admin') then raise exception 'Acceso administrativo requerido'; end if;
 if not private.valid_academic_group(education_level,grade,section) then raise exception 'Nivel, grado o sección no autorizados'; end if;
 select id into year_id from public.academic_years where active; if year_id is null then raise exception 'No existe año activo'; end if;
 insert into public.students(permanent_code,first_name,last_name,birth_date) values(trim(permanent_code),trim(first_name),trim(last_name),birth_date) returning id into sid;
 insert into public.enrollments(student_id,academic_year_id,education_level,grade,section) values(sid,year_id,trim(education_level),trim(grade),upper(trim(section)));
 insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,result,metadata) values((select auth.uid()),'student.created','student',sid,sid,'allowed',jsonb_build_object('academic_year_id',year_id,'level',trim(education_level),'grade',trim(grade),'section',upper(trim(section)))); return sid;
end; $$;

create or replace function public.admin_assign_teacher(teacher_email text,education_level text,grade text,section text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare tid uuid;year_id uuid;assignment_id uuid;
begin
 if not private.has_role('school_admin') then raise exception 'Acceso administrativo requerido'; end if;
 if not private.valid_academic_group(education_level,grade,section) then raise exception 'Nivel, grado o sección no autorizados'; end if;
 select p.id into tid from public.profiles p join public.user_roles ur on ur.user_id=p.id and ur.role='teacher' where lower(p.email)=lower(trim(teacher_email)) and p.active and ur.valid_from<=now() and(ur.valid_until is null or ur.valid_until>now());
 select id into year_id from public.academic_years where active; if tid is null or year_id is null then raise exception 'Docente o año inválido'; end if;
 insert into public.teacher_assignments(teacher_id,academic_year_id,education_level,grade,section) values(tid,year_id,trim(education_level),trim(grade),upper(trim(section))) returning id into assignment_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,result,metadata) values((select auth.uid()),'teacher_scope.assigned','teacher_assignment',assignment_id,'allowed',jsonb_build_object('teacher_id',tid,'academic_year_id',year_id)); return assignment_id;
end; $$;

revoke all on function public.admin_upsert_academic_structure(text,text,text),public.admin_create_academic_year(integer,date,date,boolean,text),public.admin_close_academic_year(uuid,text,text) from public;
grant execute on function public.admin_upsert_academic_structure(text,text,text),public.admin_create_academic_year(integer,date,date,boolean,text),public.admin_close_academic_year(uuid,text,text) to authenticated;
