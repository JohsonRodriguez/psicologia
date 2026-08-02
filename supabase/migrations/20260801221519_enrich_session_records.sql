alter table public.session_records
  add column if not exists participants jsonb not null default '[]'::jsonb,
  add column if not exists result text,
  add column if not exists academic_snapshot jsonb not null default '{}'::jsonb,
  add column if not exists updated_at timestamptz not null default now();

alter table public.session_records
  add constraint session_participants_array check (jsonb_typeof(participants) = 'array'),
  add constraint session_result_length check (result is null or length(result) between 3 and 2000),
  add constraint session_academic_snapshot_object check (jsonb_typeof(academic_snapshot) = 'object');

create or replace function public.register_case_session(target_case uuid,target_enrollment uuid,occurred_at timestamptz,session_type text,confidential_summary text,participants jsonb,result text,next_step text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare case_student uuid; enrollment_row public.enrollments%rowtype; new_session_id uuid;
begin
  if (select auth.uid()) is null or not private.sensitive_role_has_aal2() or not private.psychologist_assigned_to_case(target_case) then raise exception 'No posee asignación clínica activa o MFA vigente'; end if;
  if length(trim(confidential_summary)) not between 20 and 10000 or length(trim(session_type)) not between 3 and 120 or length(trim(result)) not between 3 and 2000 or jsonb_typeof(participants)<>'array' or jsonb_array_length(participants)=0 or pg_column_size(participants)>4096 then raise exception 'Datos de atención inválidos'; end if;
  select student_id into case_student from public.cases where id=target_case and status<>'closed';
  select * into enrollment_row from public.enrollments where id=target_enrollment;
  if case_student is null or enrollment_row.student_id is distinct from case_student then raise exception 'Contexto académico inválido'; end if;
  insert into public.session_records(case_id,enrollment_id,professional_id,occurred_at,session_type,confidential_summary,participants,result,next_step,academic_snapshot,finalized_at)
  values(target_case,target_enrollment,(select auth.uid()),occurred_at,trim(session_type),trim(confidential_summary),participants,trim(result),nullif(trim(next_step),''),jsonb_build_object('academic_year_id',enrollment_row.academic_year_id,'education_level',enrollment_row.education_level,'grade',enrollment_row.grade,'section',enrollment_row.section),now()) returning id into new_session_id;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result,metadata) values((select auth.uid()),'session.finalized','session_record',new_session_id,case_student,target_case,'allowed',jsonb_build_object('participants_count',jsonb_array_length(participants)));
  return new_session_id;
end;$$;

revoke all on function public.register_case_session(uuid,uuid,timestamptz,text,text,jsonb,text,text) from public;
grant execute on function public.register_case_session(uuid,uuid,timestamptz,text,text,jsonb,text,text) to authenticated;
revoke execute on function public.register_case_session(uuid,uuid,timestamptz,text,text,text) from authenticated;
