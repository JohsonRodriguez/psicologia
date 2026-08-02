create type public.appointment_status as enum ('scheduled','confirmed','completed','cancelled','no_show','rescheduled');

create table public.appointments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete restrict,
  case_id uuid references public.cases(id) on delete restrict,
  professional_id uuid not null references public.profiles(id) on delete restrict,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  appointment_type text not null check(length(appointment_type) between 3 and 120),
  location text not null check(length(location) between 2 and 160),
  objective text check(length(objective) <= 1000),
  status public.appointment_status not null default 'scheduled',
  rescheduled_from uuid references public.appointments(id),
  cancellation_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check(ends_at > starts_at)
);
create index appointments_professional_start_idx on public.appointments(professional_id,starts_at);
alter table public.appointments enable row level security;
create policy appointments_clinical_read on public.appointments for select to authenticated using (
  professional_id=(select auth.uid()) or (case_id is not null and private.psychologist_assigned_to_case(case_id))
);
grant select on public.appointments to authenticated;

create or replace function public.create_appointment(target_student uuid,target_case uuid,starts_at timestamptz,ends_at timestamptz,appointment_type text,location text,objective text default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare new_id uuid;
begin
  if (select auth.uid()) is null or not private.has_role('psychologist') or not private.psychologist_has_academic_scope(target_student) then raise exception 'Acceso denegado'; end if;
  if target_case is not null and not private.psychologist_assigned_to_case(target_case) then raise exception 'Sin asignación clínica'; end if;
  if ends_at<=starts_at or starts_at<now()-interval '1 day' then raise exception 'Horario inválido'; end if;
  if exists(select 1 from public.appointments where professional_id=(select auth.uid()) and status in ('scheduled','confirmed') and tstzrange(starts_at,ends_at,'[)') && tstzrange(create_appointment.starts_at,create_appointment.ends_at,'[)')) then raise exception 'Conflicto de horario'; end if;
  insert into public.appointments(student_id,case_id,professional_id,starts_at,ends_at,appointment_type,location,objective)
  values(target_student,target_case,(select auth.uid()),starts_at,ends_at,trim(appointment_type),trim(location),nullif(trim(objective),'')) returning id into new_id;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result) values((select auth.uid()),'appointment.created','appointment',new_id,target_student,target_case,'allowed');
  return new_id;
end;$$;

create or replace function public.change_appointment_status(target_appointment uuid,new_status public.appointment_status,reason text default null)
returns void language plpgsql security definer set search_path='' as $$
declare row_data public.appointments%rowtype;
begin
  select * into row_data from public.appointments where id=target_appointment for update;
  if not found or row_data.professional_id<>(select auth.uid()) then raise exception 'Cita inexistente o no autorizada'; end if;
  if new_status in ('cancelled','no_show') and length(trim(reason))<5 then raise exception 'Motivo obligatorio'; end if;
  update public.appointments set status=new_status,cancellation_reason=case when new_status in ('cancelled','no_show') then trim(reason) else cancellation_reason end,updated_at=now() where id=target_appointment;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result,reason) values((select auth.uid()),'appointment.status_changed','appointment',target_appointment,row_data.student_id,row_data.case_id,'allowed',reason);
end;$$;

revoke all on function public.create_appointment(uuid,uuid,timestamptz,timestamptz,text,text,text) from public;
revoke all on function public.change_appointment_status(uuid,public.appointment_status,text) from public;
grant execute on function public.create_appointment(uuid,uuid,timestamptz,timestamptz,text,text,text) to authenticated;
grant execute on function public.change_appointment_status(uuid,public.appointment_status,text) to authenticated;
