create or replace function public.get_my_family_students()
returns table(student_id uuid,permanent_code text,first_name text,last_name text,education_level text,grade text,section text)
language sql stable security definer set search_path='' as $$ select s.id,s.permanent_code,s.first_name,s.last_name,e.education_level,e.grade,e.section from public.guardian_relationships g join public.students s on s.id=g.student_id and s.active left join public.enrollments e on e.student_id=s.id and e.active where g.guardian_id=(select auth.uid()) and g.verified_at is not null and g.valid_from<=now() and(g.valid_until is null or g.valid_until>now());$$;
create or replace function public.get_my_family_appointments()
returns table(id uuid,student_id uuid,starts_at timestamptz,ends_at timestamptz,appointment_type text,location text,status public.appointment_status)
language sql stable security definer set search_path='' as $$ select a.id,a.student_id,a.starts_at,a.ends_at,a.appointment_type,a.location,a.status from public.appointments a where exists(select 1 from public.guardian_relationships g where g.guardian_id=(select auth.uid()) and g.student_id=a.student_id and g.verified_at is not null and(g.valid_until is null or g.valid_until>now())) and a.status not in('cancelled','rescheduled') and a.starts_at>=now()-interval '1 day';$$;
revoke all on function public.get_my_family_students(),public.get_my_family_appointments() from public;
grant execute on function public.get_my_family_students(),public.get_my_family_appointments() to authenticated;
