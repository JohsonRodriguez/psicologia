create type public.plan_status as enum ('draft','active','under_review','completed','cancelled');
create type public.assessment_status as enum ('assigned','in_progress','completed','reviewed','cancelled');

create table public.intervention_plans(
 id uuid primary key default gen_random_uuid(), case_id uuid not null references public.cases(id) on delete restrict,
 title text not null check(length(title) between 3 and 180), general_objective text not null check(length(general_objective) between 20 and 2000),
 status public.plan_status not null default 'draft', starts_on date not null, review_on date, ends_on date,
 created_by uuid not null references public.profiles(id), created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create unique index one_active_plan_per_case on public.intervention_plans(case_id) where status in ('active','under_review');
create table public.intervention_objectives(
 id uuid primary key default gen_random_uuid(), plan_id uuid not null references public.intervention_plans(id) on delete cascade,
 description text not null check(length(description) between 10 and 1000), indicator text not null check(length(indicator) between 5 and 500),
 target_date date, progress smallint not null default 0 check(progress between 0 and 100), status text not null default 'pending' check(status in('pending','in_progress','achieved','requires_support')),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.assessment_applications(
 id uuid primary key default gen_random_uuid(), case_id uuid not null references public.cases(id) on delete restrict,
 instrument_name text not null check(length(instrument_name) between 3 and 180), respondent text not null check(respondent in('student','guardian','teacher','psychologist')),
 status public.assessment_status not null default 'assigned', assigned_by uuid not null references public.profiles(id), assigned_at timestamptz not null default now(), due_on date,
 completed_at timestamptz, reviewed_at timestamptz, professional_observation text, result_summary jsonb not null default '{}'::jsonb
);

alter table public.intervention_plans enable row level security; alter table public.intervention_objectives enable row level security; alter table public.assessment_applications enable row level security;
create policy plans_case_members on public.intervention_plans for select to authenticated using(private.psychologist_assigned_to_case(case_id));
create policy objectives_case_members on public.intervention_objectives for select to authenticated using(exists(select 1 from public.intervention_plans p where p.id=plan_id and private.psychologist_assigned_to_case(p.case_id)));
create policy assessments_case_members on public.assessment_applications for select to authenticated using(private.psychologist_assigned_to_case(case_id));
grant select on public.intervention_plans,public.intervention_objectives,public.assessment_applications to authenticated;

create or replace function public.create_intervention_plan(target_case uuid,title text,general_objective text,starts_on date,review_on date)
returns uuid language plpgsql security definer set search_path='' as $$ declare new_id uuid; begin
 if not private.psychologist_assigned_to_case(target_case) then raise exception 'Sin asignación clínica'; end if;
 insert into public.intervention_plans(case_id,title,general_objective,status,starts_on,review_on,created_by) values(target_case,trim(title),trim(general_objective),'active',starts_on,review_on,(select auth.uid())) returning id into new_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result) values((select auth.uid()),'intervention_plan.created','intervention_plan',new_id,target_case,'allowed'); return new_id; end;$$;
create or replace function public.add_intervention_objective(target_plan uuid,description text,indicator text,target_date date)
returns uuid language plpgsql security definer set search_path='' as $$ declare case_value uuid;new_id uuid;begin select case_id into case_value from public.intervention_plans where id=target_plan;if not private.psychologist_assigned_to_case(case_value) then raise exception 'Sin asignación clínica';end if;insert into public.intervention_objectives(plan_id,description,indicator,target_date,status) values(target_plan,trim(description),trim(indicator),target_date,'in_progress') returning id into new_id;insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result)values((select auth.uid()),'intervention_objective.created','intervention_objective',new_id,case_value,'allowed');return new_id;end;$$;
create or replace function public.update_intervention_progress(target_objective uuid,new_progress integer)
returns void language plpgsql security definer set search_path='' as $$ declare case_value uuid;begin select p.case_id into case_value from public.intervention_objectives o join public.intervention_plans p on p.id=o.plan_id where o.id=target_objective;if not private.psychologist_assigned_to_case(case_value) or new_progress not between 0 and 100 then raise exception 'Operación no autorizada';end if;update public.intervention_objectives set progress=new_progress,status=case when new_progress=100 then 'achieved' when new_progress>0 then 'in_progress' else 'pending' end,updated_at=now() where id=target_objective;insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,metadata)values((select auth.uid()),'intervention_objective.progress','intervention_objective',target_objective,case_value,'allowed',jsonb_build_object('progress',new_progress));end;$$;
create or replace function public.assign_assessment(target_case uuid,instrument_name text,respondent text,due_on date)
returns uuid language plpgsql security definer set search_path='' as $$ declare new_id uuid;begin if not private.psychologist_assigned_to_case(target_case) then raise exception 'Sin asignación clínica';end if;insert into public.assessment_applications(case_id,instrument_name,respondent,assigned_by,due_on)values(target_case,trim(instrument_name),respondent,(select auth.uid()),due_on)returning id into new_id;insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result)values((select auth.uid()),'assessment.assigned','assessment',new_id,target_case,'allowed');return new_id;end;$$;

revoke all on function public.create_intervention_plan(uuid,text,text,date,date),public.add_intervention_objective(uuid,text,text,date),public.update_intervention_progress(uuid,integer),public.assign_assessment(uuid,text,text,date) from public;
grant execute on function public.create_intervention_plan(uuid,text,text,date,date),public.add_intervention_objective(uuid,text,text,date),public.update_intervention_progress(uuid,integer),public.assign_assessment(uuid,text,text,date) to authenticated;
