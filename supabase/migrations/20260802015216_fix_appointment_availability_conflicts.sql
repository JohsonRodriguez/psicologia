create or replace function private.create_appointment(target_student uuid,target_case uuid,starts_at timestamptz,ends_at timestamptz,appointment_type text,location text,objective text default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare new_id uuid;
begin
  if (select auth.uid()) is null or not private.current_session_is_active() or not private.sensitive_role_has_aal2() or not private.has_role('psychologist') or not private.psychologist_has_academic_scope(target_student) then raise exception 'Acceso denegado'; end if;
  if target_case is not null and not private.psychologist_assigned_to_case(target_case) then raise exception 'Sin asignación clínica'; end if;
  if ends_at<=starts_at or starts_at<now()-interval '1 day' then raise exception 'Horario inválido'; end if;
  if exists(select 1 from public.appointments a where a.professional_id=(select auth.uid()) and a.status in ('scheduled','confirmed') and tstzrange(a.starts_at,a.ends_at,'[)') && tstzrange(create_appointment.starts_at,create_appointment.ends_at,'[)'))
     or exists(select 1 from public.availability_blocks b where b.professional_id=(select auth.uid()) and tstzrange(b.starts_at,b.ends_at,'[)') && tstzrange(create_appointment.starts_at,create_appointment.ends_at,'[)'))
  then raise exception 'Conflicto de horario o disponibilidad'; end if;
  insert into public.appointments(student_id,case_id,professional_id,starts_at,ends_at,appointment_type,location,objective)
  values(target_student,target_case,(select auth.uid()),starts_at,ends_at,trim(appointment_type),trim(location),nullif(trim(objective),'')) returning id into new_id;
  insert into public.appointment_participants(appointment_id,participant_type,display_label,attendance_status)
  select new_id,'student',trim(s.first_name||' '||s.last_name),'confirmed' from public.students s where s.id=target_student;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result) values((select auth.uid()),'appointment.created','appointment',new_id,target_student,target_case,'allowed');
  return new_id;
end; $$;
