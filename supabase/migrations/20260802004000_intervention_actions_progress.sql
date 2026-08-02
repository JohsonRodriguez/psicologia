create table public.intervention_actions(
 id uuid primary key default gen_random_uuid(), plan_id uuid not null references public.intervention_plans(id) on delete cascade,
 objective_id uuid references public.intervention_objectives(id) on delete set null, title text not null check(length(title) between 3 and 180),
 description text not null check(length(description) between 10 and 2000), responsible_id uuid references public.profiles(id),
 responsible_label text not null check(length(responsible_label) between 2 and 160), scope text not null check(scope in('student','family','classroom','psychology')),
 frequency text not null check(length(frequency) between 2 and 160), due_on date,
 status text not null default 'pending' check(status in('pending','in_progress','completed','cancelled')),
 created_by uuid not null references public.profiles(id), created_at timestamptz not null default now(), completed_at timestamptz
);
create table public.intervention_progress_entries(
 id uuid primary key default gen_random_uuid(), plan_id uuid not null references public.intervention_plans(id) on delete cascade,
 objective_id uuid not null references public.intervention_objectives(id) on delete cascade,
 previous_progress smallint not null check(previous_progress between 0 and 100), new_progress smallint not null check(new_progress between 0 and 100),
 note text not null check(length(note) between 10 and 3000), evidence_reference text check(evidence_reference is null or length(evidence_reference) between 3 and 500),
 recorded_by uuid not null references public.profiles(id), recorded_at timestamptz not null default now()
);
create index intervention_actions_plan_idx on public.intervention_actions(plan_id,status,due_on);
create index intervention_progress_objective_idx on public.intervention_progress_entries(objective_id,recorded_at desc);
alter table public.intervention_actions enable row level security;
alter table public.intervention_progress_entries enable row level security;
create policy intervention_actions_case_members on public.intervention_actions for select to authenticated using(exists(select 1 from public.intervention_plans p where p.id=plan_id and private.psychologist_assigned_to_case(p.case_id)));
create policy intervention_progress_case_members on public.intervention_progress_entries for select to authenticated using(exists(select 1 from public.intervention_plans p where p.id=plan_id and private.psychologist_assigned_to_case(p.case_id)));
create policy intervention_actions_active_session on public.intervention_actions as restrictive for all to authenticated using(private.current_session_is_active()) with check(private.current_session_is_active());
create policy intervention_progress_active_session on public.intervention_progress_entries as restrictive for all to authenticated using(private.current_session_is_active()) with check(private.current_session_is_active());
grant select on public.intervention_actions,public.intervention_progress_entries to authenticated;

create or replace function public.add_intervention_action(target_plan uuid,target_objective uuid,title text,description text,responsible_email text,responsible_label text,scope text,frequency text,due_on date)
returns uuid language plpgsql security definer set search_path = '' as $$
declare case_value uuid; rid uuid; new_id uuid;
begin
 select case_id into case_value from public.intervention_plans where id=target_plan and status in('active','under_review');
 if not private.sensitive_role_has_aal2() or not private.psychologist_assigned_to_case(case_value) or scope not in('student','family','classroom','psychology') then raise exception 'Plan no autorizado'; end if;
 if target_objective is not null and not exists(select 1 from public.intervention_objectives where id=target_objective and plan_id=target_plan) then raise exception 'Objetivo inválido'; end if;
 if nullif(trim(responsible_email),'') is not null then
  select id into rid from public.profiles where lower(email)=lower(trim(responsible_email)) and active;
  if rid is null then raise exception 'Responsable no registrado'; end if;
 end if;
 insert into public.intervention_actions(plan_id,objective_id,title,description,responsible_id,responsible_label,scope,frequency,due_on,created_by)
 values(target_plan,target_objective,trim(title),trim(description),rid,trim(responsible_label),scope,trim(frequency),due_on,(select auth.uid())) returning id into new_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,metadata)
 values((select auth.uid()),'intervention_action.created','intervention_action',new_id,case_value,'allowed',jsonb_build_object('scope',scope,'responsible_id',rid));
 return new_id;
end; $$;

create or replace function public.record_intervention_progress(target_objective uuid,new_progress integer,note text,evidence_reference text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare case_value uuid; plan_value uuid; previous_value integer; entry_id uuid;
begin
 select p.case_id,p.id,o.progress into case_value,plan_value,previous_value from public.intervention_objectives o join public.intervention_plans p on p.id=o.plan_id where o.id=target_objective for update of o;
 if not private.sensitive_role_has_aal2() or not private.psychologist_assigned_to_case(case_value) or new_progress not between 0 and 100 or length(trim(note)) not between 10 and 3000 then raise exception 'Registro de progreso inválido'; end if;
 update public.intervention_objectives set progress=new_progress,status=case when new_progress=100 then 'achieved' when new_progress>0 then 'in_progress' else 'pending' end,updated_at=now() where id=target_objective;
 insert into public.intervention_progress_entries(plan_id,objective_id,previous_progress,new_progress,note,evidence_reference,recorded_by)
 values(plan_value,target_objective,previous_value,new_progress,trim(note),nullif(trim(evidence_reference),''),(select auth.uid())) returning id into entry_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,metadata)
 values((select auth.uid()),'intervention_progress.recorded','intervention_progress',entry_id,case_value,'allowed',jsonb_build_object('objective_id',target_objective,'previous_progress',previous_value,'new_progress',new_progress,'evidence_reference',nullif(trim(evidence_reference),'')));
 return entry_id;
end; $$;
revoke all on function public.add_intervention_action(uuid,uuid,text,text,text,text,text,text,date),public.record_intervention_progress(uuid,integer,text,text) from public;
grant execute on function public.add_intervention_action(uuid,uuid,text,text,text,text,text,text,date),public.record_intervention_progress(uuid,integer,text,text) to authenticated;
