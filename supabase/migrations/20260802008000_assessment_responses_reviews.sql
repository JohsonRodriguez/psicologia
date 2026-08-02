create table public.assessment_responses(
 id uuid primary key default gen_random_uuid(), application_id uuid not null unique references public.assessment_applications(id) on delete restrict,
 raw_answers jsonb not null check(jsonb_typeof(raw_answers)='object' and pg_column_size(raw_answers)<=131072),
 submitted_by uuid not null references public.profiles(id), source text not null check(source in('digital','paper_transcription','professional_observation')),
 submitted_at timestamptz not null default now(), locked_at timestamptz not null default now()
);
create table public.assessment_reviews(
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.assessment_applications(id) on delete restrict,
 response_id uuid not null references public.assessment_responses(id) on delete restrict,
 interpretation text not null check(length(interpretation) between 20 and 10000), indicators jsonb not null default '{}',
 reviewer_id uuid not null references public.profiles(id), decision text not null check(decision in('reviewed','requires_follow_up','invalidated')),
 reviewed_at timestamptz not null default now(), unique(application_id,response_id)
);
alter table public.assessment_responses enable row level security;alter table public.assessment_reviews enable row level security;
create policy assessment_responses_clinical_read on public.assessment_responses for select to authenticated using(exists(select 1 from public.assessment_applications a where a.id=application_id and private.psychologist_assigned_to_case(a.case_id)));
create policy assessment_reviews_clinical_read on public.assessment_reviews for select to authenticated using(exists(select 1 from public.assessment_applications a where a.id=application_id and private.psychologist_assigned_to_case(a.case_id)));
create policy assessment_responses_active_session on public.assessment_responses as restrictive for all to authenticated using(private.current_session_is_active())with check(private.current_session_is_active());
create policy assessment_reviews_active_session on public.assessment_reviews as restrictive for all to authenticated using(private.current_session_is_active())with check(private.current_session_is_active());
grant select on public.assessment_responses,public.assessment_reviews to authenticated;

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
revoke all on function private.record_assessment_response(uuid,jsonb,text),private.review_assessment_response(uuid,text,jsonb,text)from public,anon;
grant execute on function private.record_assessment_response(uuid,jsonb,text),private.review_assessment_response(uuid,text,jsonb,text)to authenticated;
create or replace function public.record_assessment_response(target_application uuid,answers jsonb,response_source text)returns uuid language sql security invoker set search_path = '' as $$select private.record_assessment_response(target_application,answers,response_source);$$;
create or replace function public.review_assessment_response(target_response uuid,interpretation text,indicators jsonb,decision text)returns uuid language sql security invoker set search_path = '' as $$select private.review_assessment_response(target_response,interpretation,indicators,decision);$$;
revoke all on function public.record_assessment_response(uuid,jsonb,text),public.review_assessment_response(uuid,text,jsonb,text)from public,anon;
grant execute on function public.record_assessment_response(uuid,jsonb,text),public.review_assessment_response(uuid,text,jsonb,text)to authenticated;
