create or replace function private.record_assessment_response(target_application uuid,answers jsonb,response_source text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare app public.assessment_applications%rowtype;response_id uuid;
begin
 select*into app from public.assessment_applications where id=target_application for update;
 if not private.sensitive_role_has_aal2()or not private.psychologist_assigned_to_case(app.case_id)or app.status not in('assigned','in_progress')or jsonb_typeof(answers)<>'object'or pg_column_size(answers)>131072 or response_source not in('digital','paper_transcription','professional_observation')then raise exception'Respuesta no autorizada o inválida';end if;
 insert into public.assessment_responses(application_id,raw_answers,submitted_by,source)values(app.id,answers,(select auth.uid()),response_source)returning id into response_id;
 update public.assessment_applications set status='completed',completed_at=now()where id=app.id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,metadata)values((select auth.uid()),'assessment_response.recorded','assessment_response',response_id,app.case_id,'allowed',jsonb_build_object('application_id',app.id,'source',response_source,'answer_keys',(select count(*)from jsonb_object_keys(answers))));
 return response_id;
end; $$;

create or replace function private.review_assessment_response(target_response uuid,interpretation text,indicators jsonb,decision text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare app_id uuid;case_value uuid;review_id uuid;
begin
 select r.application_id,a.case_id into app_id,case_value from public.assessment_responses r join public.assessment_applications a on a.id=r.application_id where r.id=target_response;
 if not private.sensitive_role_has_aal2()or not private.psychologist_assigned_to_case(case_value)or length(trim(interpretation))not between 20 and 10000 or jsonb_typeof(indicators)<>'object'or decision not in('reviewed','requires_follow_up','invalidated')then raise exception'Revisión no autorizada o inválida';end if;
 insert into public.assessment_reviews(application_id,response_id,interpretation,indicators,reviewer_id,decision)values(app_id,target_response,trim(interpretation),indicators,(select auth.uid()),decision)returning id into review_id;
 update public.assessment_applications set status=case when decision='invalidated'then'cancelled'::public.assessment_status else'reviewed'::public.assessment_status end,reviewed_at=now(),professional_observation=trim(interpretation),result_summary=indicators where id=app_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,metadata)values((select auth.uid()),'assessment_response.reviewed','assessment_review',review_id,case_value,'allowed',jsonb_build_object('application_id',app_id,'response_id',target_response,'decision',decision));
 return review_id;
end; $$;
