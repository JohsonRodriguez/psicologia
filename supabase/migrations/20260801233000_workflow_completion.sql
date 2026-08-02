create or replace function public.reschedule_appointment(
  target_appointment uuid,
  new_starts_at timestamptz,
  new_ends_at timestamptz,
  reason text
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare previous public.appointments%rowtype; new_id uuid;
begin
  if not private.sensitive_role_has_aal2() then raise exception 'MFA requerido'; end if;
  select * into previous from public.appointments where id = target_appointment for update;
  if not found or previous.professional_id <> (select auth.uid()) then raise exception 'Cita inexistente o no autorizada'; end if;
  if previous.status not in ('scheduled','confirmed') then raise exception 'La cita no puede reprogramarse'; end if;
  if new_ends_at <= new_starts_at or new_starts_at <= now() or length(trim(reason)) < 5 then raise exception 'Nueva fecha o motivo inválido'; end if;
  if exists (
    select 1 from public.appointments a
    where a.professional_id = previous.professional_id and a.id <> target_appointment
      and a.status in ('scheduled','confirmed')
      and tstzrange(a.starts_at,a.ends_at,'[)') && tstzrange(new_starts_at,new_ends_at,'[)')
  ) then raise exception 'Conflicto de horario'; end if;
  update public.appointments set status='rescheduled', cancellation_reason=trim(reason), updated_at=now() where id=target_appointment;
  insert into public.appointments(student_id,case_id,professional_id,starts_at,ends_at,appointment_type,location,objective,status,rescheduled_from)
  values(previous.student_id,previous.case_id,previous.professional_id,new_starts_at,new_ends_at,previous.appointment_type,previous.location,previous.objective,'scheduled',previous.id)
  returning id into new_id;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result,reason,metadata)
  values((select auth.uid()),'appointment.rescheduled','appointment',new_id,previous.student_id,previous.case_id,'allowed',trim(reason),jsonb_build_object('previous_id',previous.id));
  return new_id;
end; $$;

create or replace function public.revoke_recommendation(target_recommendation uuid, reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare recommendation public.shared_recommendations%rowtype;
begin
  if not private.sensitive_role_has_aal2() then raise exception 'MFA requerido'; end if;
  select * into recommendation from public.shared_recommendations where id=target_recommendation for update;
  if not found or not private.psychologist_assigned_to_case(recommendation.case_id) then raise exception 'Recomendación no autorizada'; end if;
  if not recommendation.active or recommendation.revoked_at is not null then raise exception 'La recomendación ya fue revocada'; end if;
  if length(trim(reason)) < 5 then raise exception 'Motivo obligatorio'; end if;
  update public.shared_recommendations set active=false, revoked_at=now() where id=target_recommendation;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result,reason)
  values((select auth.uid()),'recommendation.revoked','shared_recommendation',recommendation.id,recommendation.student_id,recommendation.case_id,'allowed',trim(reason));
end; $$;

create or replace function public.record_assessment_result(
  target_assessment uuid,
  new_status public.assessment_status,
  observation text,
  result_summary jsonb default '{}'::jsonb
) returns void language plpgsql security definer set search_path = '' as $$
declare assessment public.assessment_applications%rowtype;
begin
  if not private.sensitive_role_has_aal2() then raise exception 'MFA requerido'; end if;
  select * into assessment from public.assessment_applications where id=target_assessment for update;
  if not found or not private.psychologist_assigned_to_case(assessment.case_id) then raise exception 'Evaluación no autorizada'; end if;
  if new_status not in ('in_progress','completed','reviewed','cancelled') then raise exception 'Estado inválido'; end if;
  if new_status in ('completed','reviewed') and length(trim(observation)) < 10 then raise exception 'Observación profesional obligatoria'; end if;
  if jsonb_typeof(result_summary) <> 'object' or pg_column_size(result_summary) > 16384 then raise exception 'Resumen de resultados inválido'; end if;
  update public.assessment_applications set
    status=new_status,
    professional_observation=nullif(trim(observation),''),
    result_summary=record_assessment_result.result_summary,
    completed_at=case when new_status in ('completed','reviewed') then coalesce(completed_at,now()) else completed_at end,
    reviewed_at=case when new_status='reviewed' then now() else reviewed_at end
  where id=target_assessment;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,metadata)
  values((select auth.uid()),'assessment.result_recorded','assessment',assessment.id,assessment.case_id,'allowed',jsonb_build_object('status',new_status));
end; $$;

revoke all on function public.reschedule_appointment(uuid,timestamptz,timestamptz,text), public.revoke_recommendation(uuid,text), public.record_assessment_result(uuid,public.assessment_status,text,jsonb) from public;
grant execute on function public.reschedule_appointment(uuid,timestamptz,timestamptz,text), public.revoke_recommendation(uuid,text), public.record_assessment_result(uuid,public.assessment_status,text,jsonb) to authenticated;
