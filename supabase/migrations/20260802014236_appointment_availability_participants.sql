create table public.availability_blocks (
  id uuid primary key default gen_random_uuid(),
  professional_id uuid not null references public.profiles(id) on delete restrict,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  block_type text not null default 'unavailable' check (block_type in ('unavailable','administrative','meeting','leave')),
  title text not null check (length(trim(title)) between 3 and 120),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

create index availability_blocks_professional_time_idx
  on public.availability_blocks (professional_id, starts_at, ends_at);

create table public.appointment_participants (
  id uuid primary key default gen_random_uuid(),
  appointment_id uuid not null references public.appointments(id) on delete cascade,
  participant_type text not null check (participant_type in ('student','guardian','teacher','psychologist','other')),
  participant_profile_id uuid references public.profiles(id) on delete restrict,
  display_label text not null check (length(trim(display_label)) between 2 and 120),
  attendance_status text not null default 'invited' check (attendance_status in ('invited','confirmed','attended','absent','cancelled')),
  created_at timestamptz not null default now(),
  unique (appointment_id, participant_type, display_label)
);

create index appointment_participants_appointment_idx on public.appointment_participants (appointment_id);

alter table public.availability_blocks enable row level security;
alter table public.appointment_participants enable row level security;

create policy availability_owner_read on public.availability_blocks
for select to authenticated
using (professional_id = (select auth.uid()));

create policy participants_appointment_owner_read on public.appointment_participants
for select to authenticated
using (
  exists (
    select 1 from public.appointments a
    where a.id = appointment_id
      and (a.professional_id = (select auth.uid()) or (a.case_id is not null and private.psychologist_assigned_to_case(a.case_id)))
  )
);

create policy availability_active_session on public.availability_blocks
as restrictive for all to authenticated
using (private.current_session_is_active())
with check (private.current_session_is_active());

create policy participants_active_session on public.appointment_participants
as restrictive for all to authenticated
using (private.current_session_is_active())
with check (private.current_session_is_active());

grant select on public.availability_blocks, public.appointment_participants to authenticated;

create or replace function private.create_availability_block(
  starts_at timestamptz,
  ends_at timestamptz,
  block_type text,
  title text
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare new_id uuid;
begin
  if (select auth.uid()) is null
     or not private.current_session_is_active()
     or not private.sensitive_role_has_aal2()
     or not (private.has_role('psychologist') or private.has_role('psychology_coordinator'))
     or ends_at <= starts_at
     or starts_at < now() - interval '1 day'
     or block_type not in ('unavailable','administrative','meeting','leave')
     or length(trim(title)) not between 3 and 120
  then raise exception 'Bloqueo de disponibilidad inválido'; end if;

  if exists (
    select 1 from public.appointments a
    where a.professional_id = (select auth.uid())
      and a.status in ('scheduled','confirmed')
      and tstzrange(a.starts_at,a.ends_at,'[)') && tstzrange(create_availability_block.starts_at,create_availability_block.ends_at,'[)')
  ) or exists (
    select 1 from public.availability_blocks b
    where b.professional_id = (select auth.uid())
      and tstzrange(b.starts_at,b.ends_at,'[)') && tstzrange(create_availability_block.starts_at,create_availability_block.ends_at,'[)')
  ) then raise exception 'Conflicto con una cita o bloqueo existente'; end if;

  insert into public.availability_blocks(professional_id,starts_at,ends_at,block_type,title,created_by)
  values((select auth.uid()),starts_at,ends_at,block_type,trim(title),(select auth.uid()))
  returning id into new_id;

  insert into public.audit_events(actor_id,action,resource_type,resource_id,result,metadata)
  values((select auth.uid()),'availability.created','availability_block',new_id,'allowed',jsonb_build_object('starts_at',starts_at,'ends_at',ends_at,'block_type',block_type));
  return new_id;
end; $$;

create or replace function private.delete_availability_block(target_block uuid, reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare block_row public.availability_blocks%rowtype;
begin
  if not private.current_session_is_active() or not private.sensitive_role_has_aal2() or length(trim(reason)) < 5
  then raise exception 'Operación no autorizada o motivo inválido'; end if;
  select * into block_row from public.availability_blocks
  where id = target_block and professional_id = (select auth.uid()) for update;
  if not found then raise exception 'Bloqueo no disponible'; end if;
  delete from public.availability_blocks where id = target_block;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,result,reason,metadata)
  values((select auth.uid()),'availability.deleted','availability_block',target_block,'allowed',trim(reason),jsonb_build_object('starts_at',block_row.starts_at,'ends_at',block_row.ends_at,'block_type',block_row.block_type));
end; $$;

create or replace function private.add_appointment_participant(
  target_appointment uuid,
  participant_type text,
  display_label text,
  participant_email text default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare appointment_row public.appointments%rowtype; profile_value uuid; new_id uuid;
begin
  if not private.current_session_is_active() or not private.sensitive_role_has_aal2()
     or participant_type not in ('student','guardian','teacher','psychologist','other')
     or length(trim(display_label)) not between 2 and 120
  then raise exception 'Participante inválido'; end if;
  select * into appointment_row from public.appointments where id = target_appointment;
  if not found or appointment_row.professional_id <> (select auth.uid()) then raise exception 'Cita no autorizada'; end if;
  if nullif(trim(participant_email),'') is not null then
    select id into profile_value from public.profiles where lower(email)=lower(trim(participant_email)) and active;
    if profile_value is null then raise exception 'Perfil participante no encontrado'; end if;
  end if;
  insert into public.appointment_participants(appointment_id,participant_type,participant_profile_id,display_label)
  values(target_appointment,participant_type,profile_value,trim(display_label)) returning id into new_id;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result,metadata)
  values((select auth.uid()),'appointment.participant_added','appointment_participant',new_id,appointment_row.student_id,appointment_row.case_id,'allowed',jsonb_build_object('participant_type',participant_type));
  return new_id;
end; $$;

-- Enforce availability blocks in the existing appointment workflows.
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

create or replace function private.reschedule_appointment(target_appointment uuid,new_starts_at timestamptz,new_ends_at timestamptz,reason text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare previous public.appointments%rowtype; new_id uuid;
begin
  if not private.current_session_is_active() or not private.sensitive_role_has_aal2() then raise exception 'MFA requerido'; end if;
  select * into previous from public.appointments where id=target_appointment for update;
  if not found or previous.professional_id<>(select auth.uid()) then raise exception 'Cita inexistente o no autorizada'; end if;
  if previous.status not in ('scheduled','confirmed') then raise exception 'La cita no puede reprogramarse'; end if;
  if new_ends_at<=new_starts_at or new_starts_at<=now() or length(trim(reason))<5 then raise exception 'Nueva fecha o motivo inválido'; end if;
  if exists(select 1 from public.appointments a where a.professional_id=previous.professional_id and a.id<>target_appointment and a.status in ('scheduled','confirmed') and tstzrange(a.starts_at,a.ends_at,'[)')&&tstzrange(new_starts_at,new_ends_at,'[)'))
     or exists(select 1 from public.availability_blocks b where b.professional_id=previous.professional_id and tstzrange(b.starts_at,b.ends_at,'[)')&&tstzrange(new_starts_at,new_ends_at,'[)'))
  then raise exception 'Conflicto de horario o disponibilidad'; end if;
  update public.appointments set status='rescheduled',cancellation_reason=trim(reason),updated_at=now() where id=target_appointment;
  insert into public.appointments(student_id,case_id,professional_id,starts_at,ends_at,appointment_type,location,objective,status,rescheduled_from)
  values(previous.student_id,previous.case_id,previous.professional_id,new_starts_at,new_ends_at,previous.appointment_type,previous.location,previous.objective,'scheduled',previous.id) returning id into new_id;
  insert into public.appointment_participants(appointment_id,participant_type,participant_profile_id,display_label,attendance_status)
  select new_id,participant_type,participant_profile_id,display_label,'invited' from public.appointment_participants where appointment_id=target_appointment;
  insert into public.audit_events(actor_id,action,resource_type,resource_id,student_id,case_id,result,reason,metadata)
  values((select auth.uid()),'appointment.rescheduled','appointment',new_id,previous.student_id,previous.case_id,'allowed',trim(reason),jsonb_build_object('previous_id',previous.id));
  return new_id;
end; $$;

create function public.create_availability_block(starts_at timestamptz,ends_at timestamptz,block_type text,title text)
returns uuid language sql security invoker set search_path='' as $$select private.create_availability_block(starts_at,ends_at,block_type,title);$$;
create function public.delete_availability_block(target_block uuid,reason text)
returns void language sql security invoker set search_path='' as $$select private.delete_availability_block(target_block,reason);$$;
create function public.add_appointment_participant(target_appointment uuid,participant_type text,display_label text,participant_email text default null)
returns uuid language sql security invoker set search_path='' as $$select private.add_appointment_participant(target_appointment,participant_type,display_label,participant_email);$$;

revoke all on function private.create_availability_block(timestamptz,timestamptz,text,text), private.delete_availability_block(uuid,text), private.add_appointment_participant(uuid,text,text,text) from public,anon;
revoke all on function public.create_availability_block(timestamptz,timestamptz,text,text), public.delete_availability_block(uuid,text), public.add_appointment_participant(uuid,text,text,text) from public,anon;
grant execute on function private.create_availability_block(timestamptz,timestamptz,text,text), private.delete_availability_block(uuid,text), private.add_appointment_participant(uuid,text,text,text) to authenticated;
grant execute on function public.create_availability_block(timestamptz,timestamptz,text,text), public.delete_availability_block(uuid,text), public.add_appointment_participant(uuid,text,text,text) to authenticated;
