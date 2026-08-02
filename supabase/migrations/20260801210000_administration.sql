create policy profiles_admin_read on public.profiles for select to authenticated using(private.has_role('school_admin') or private.has_role('technical_admin'));
create policy roles_admin_read on public.user_roles for select to authenticated using(private.has_role('school_admin') or private.has_role('technical_admin'));
create policy enrollments_admin_read on public.enrollments for select to authenticated using(private.has_role('school_admin'));
create policy teacher_assignments_admin_read on public.teacher_assignments for select to authenticated using(private.has_role('school_admin'));
create policy guardian_relations_admin_read on public.guardian_relationships for select to authenticated using(private.has_role('school_admin'));
grant select on public.teacher_assignments to authenticated;

create or replace function public.admin_create_student(permanent_code text,first_name text,last_name text,birth_date date,education_level text,grade text,section text)
returns uuid language plpgsql security definer set search_path='' as $$declare sid uuid;year_id uuid;eid uuid;begin
 if not private.has_role('school_admin')then raise exception 'Acceso administrativo requerido';end if;
 select id into year_id from public.academic_years where active; if year_id is null then raise exception 'No existe año activo';end if;
 insert into public.students(permanent_code,first_name,last_name,birth_date)values(trim(permanent_code),trim(first_name),trim(last_name),birth_date)returning id into sid;
 insert into public.enrollments(student_id,academic_year_id,education_level,grade,section)values(sid,year_id,trim(education_level),trim(grade),trim(section))returning id into eid;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,result)values((select auth.uid()),'student.created','student',sid,sid,'allowed');return sid;end;$$;
create or replace function public.admin_assign_teacher(teacher_email text,education_level text,grade text,section text)
returns uuid language plpgsql security definer set search_path='' as $$declare tid uuid;year_id uuid;assignment_id uuid;begin
 if not private.has_role('school_admin')then raise exception 'Acceso administrativo requerido';end if;
 select p.id into tid from public.profiles p join public.user_roles ur on ur.user_id=p.id and ur.role='teacher' where lower(p.email)=lower(trim(teacher_email)) and p.active;
 select id into year_id from public.academic_years where active;if tid is null or year_id is null then raise exception 'Docente o año inválido';end if;
 insert into public.teacher_assignments(teacher_id,academic_year_id,education_level,grade,section)values(tid,year_id,trim(education_level),trim(grade),trim(section))returning id into assignment_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,result,metadata)values((select auth.uid()),'teacher_scope.assigned','teacher_assignment',assignment_id,'allowed',jsonb_build_object('teacher_id',tid));return assignment_id;end;$$;
create or replace function public.admin_link_guardian(guardian_email text,target_student uuid,relationship text)
returns uuid language plpgsql security definer set search_path='' as $$declare gid uuid;relation_id uuid;begin
 if not private.has_role('school_admin')then raise exception 'Acceso administrativo requerido';end if;
 select p.id into gid from public.profiles p join public.user_roles ur on ur.user_id=p.id and ur.role='guardian' where lower(p.email)=lower(trim(guardian_email)) and p.active;if gid is null then raise exception 'Apoderado no encontrado';end if;
 insert into public.guardian_relationships(guardian_id,student_id,relationship,verified_at)values(gid,target_student,trim(relationship),now())on conflict(guardian_id,student_id)do update set relationship=excluded.relationship,verified_at=now(),valid_until=null returning id into relation_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,result)values((select auth.uid()),'guardian.linked','guardian_relationship',relation_id,target_student,'allowed');return relation_id;end;$$;
revoke all on function public.admin_create_student(text,text,text,date,text,text,text),public.admin_assign_teacher(text,text,text,text),public.admin_link_guardian(text,uuid,text)from public;
grant execute on function public.admin_create_student(text,text,text,date,text,text,text),public.admin_assign_teacher(text,text,text,text),public.admin_link_guardian(text,uuid,text)to authenticated;
