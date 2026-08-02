-- Operaciones clínicas atómicas y auditadas.

create or replace function public.convert_referral_to_case(target_referral uuid, opening_reason text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  referral_row public.referrals%rowtype;
  new_case_id uuid;
begin
  if (select auth.uid()) is null or not private.has_role('psychologist') then
    raise exception 'Acción reservada a Psicología';
  end if;
  if length(trim(opening_reason)) not between 20 and 1000 then
    raise exception 'El fundamento debe contener entre 20 y 1000 caracteres';
  end if;

  select * into referral_row from public.referrals where id = target_referral for update;
  if not found or not private.psychologist_has_academic_scope(referral_row.student_id) then
    raise exception 'Derivación inexistente o fuera de alcance';
  end if;
  if referral_row.status not in ('under_review','under_assessment','information_requested') then
    raise exception 'La derivación no puede convertirse desde su estado actual';
  end if;

  insert into public.cases(student_id,source_referral_id,opened_by,opening_reason,priority,status)
  values(referral_row.student_id,referral_row.id,(select auth.uid()),trim(opening_reason),referral_row.priority,'assessment')
  returning id into new_case_id;

  insert into public.case_assignments(case_id,psychologist_id,responsibility,assigned_by)
  values(new_case_id,(select auth.uid()),'primary',(select auth.uid()));

  update public.referrals set status='converted_to_case',updated_at=now() where id=referral_row.id;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result,reason)
  values((select auth.uid()),'case.created_from_referral','case',new_case_id,referral_row.student_id,new_case_id,'allowed',trim(opening_reason));
  return new_case_id;
end;
$$;

create or replace function public.register_case_session(target_case uuid, target_enrollment uuid, occurred_at timestamptz, session_type text, confidential_summary text, next_step text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  case_student uuid;
  enrollment_student uuid;
  new_session_id uuid;
begin
  if (select auth.uid()) is null or not private.psychologist_assigned_to_case(target_case) then
    raise exception 'No posee asignación clínica activa';
  end if;
  if length(trim(confidential_summary)) not between 20 and 10000 or length(trim(session_type)) not between 3 and 120 then
    raise exception 'Datos de atención inválidos';
  end if;
  select student_id into case_student from public.cases where id=target_case and status <> 'closed';
  select student_id into enrollment_student from public.enrollments where id=target_enrollment;
  if case_student is null or enrollment_student is distinct from case_student then raise exception 'Contexto académico inválido'; end if;

  insert into public.session_records(case_id,enrollment_id,professional_id,occurred_at,session_type,confidential_summary,next_step,finalized_at)
  values(target_case,target_enrollment,(select auth.uid()),occurred_at,trim(session_type),trim(confidential_summary),nullif(trim(next_step),''),now())
  returning id into new_session_id;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result)
  values((select auth.uid()),'session.finalized','session_record',new_session_id,case_student,target_case,'allowed');
  return new_session_id;
end;
$$;

revoke all on function public.convert_referral_to_case(uuid,text) from public;
revoke all on function public.register_case_session(uuid,uuid,timestamptz,text,text,text) from public;
grant execute on function public.convert_referral_to_case(uuid,text) to authenticated;
grant execute on function public.register_case_session(uuid,uuid,timestamptz,text,text,text) to authenticated;
