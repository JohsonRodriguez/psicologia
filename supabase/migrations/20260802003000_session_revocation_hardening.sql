-- Immediate access revocation. A removed GoTrue session cannot continue using
-- its still-unexpired access token against protected institutional data.
create table public.session_revocations (
  id bigint generated always as identity primary key,
  target_user_id uuid not null references public.profiles(id) on delete restrict,
  actor_id uuid not null references public.profiles(id) on delete restrict,
  reason text not null check (length(reason) between 10 and 1000),
  trigger_type text not null check (trigger_type in ('manual','role_removed','assignment_removed','risk_detected','account_disabled')),
  sessions_revoked integer not null default 0 check (sessions_revoked >= 0),
  occurred_at timestamptz not null default now()
);

alter table public.session_revocations enable row level security;
create policy session_revocations_admin_read on public.session_revocations for select to authenticated
using (private.has_role('school_admin') or private.has_role('technical_admin') or private.has_role('psychology_coordinator'));
grant select on public.session_revocations to authenticated;

create or replace function private.current_session_is_active()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    exists (
      select 1
      from auth.sessions s
      where s.id = nullif((select auth.jwt() ->> 'session_id'), '')::uuid
        and s.user_id = (select auth.uid())
    ),
    false
  );
$$;

revoke all on function private.current_session_is_active() from public;
grant execute on function private.current_session_is_active() to authenticated, service_role;

create or replace function public.current_session_is_active()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$ select private.current_session_is_active(); $$;

revoke all on function public.current_session_is_active() from public, anon;
grant execute on function public.current_session_is_active() to authenticated;

-- Only the server-side service role can invoke this exposed invoker wrapper.
-- The privileged implementation stays in the non-exposed private schema.
create or replace function private.revoke_user_sessions(
  target_user uuid,
  responsible uuid,
  revocation_reason text,
  trigger_kind text,
  disable_account boolean default false
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  revoked_count integer;
begin
  if target_user is null or responsible is null
    or length(trim(revocation_reason)) not between 10 and 1000
    or trigger_kind not in ('manual','role_removed','assignment_removed','risk_detected','account_disabled')
    or not exists (select 1 from public.profiles where id = responsible and active)
  then
    raise exception 'Solicitud de revocación inválida';
  end if;

  delete from auth.sessions where user_id = target_user;
  get diagnostics revoked_count = row_count;

  if disable_account then
    update public.profiles set active = false, updated_at = now() where id = target_user;
    update public.user_roles set valid_until = coalesce(valid_until, now())
      where user_id = target_user and valid_until is null;
    update public.teacher_assignments set valid_until = coalesce(valid_until, now())
      where teacher_id = target_user and valid_until is null;
    update public.psychologist_scope_assignments set valid_until = coalesce(valid_until, now())
      where psychologist_id = target_user and valid_until is null;
    update public.case_assignments set valid_until = coalesce(valid_until, now())
      where psychologist_id = target_user and valid_until is null;
  end if;

  insert into public.session_revocations(target_user_id, actor_id, reason, trigger_type, sessions_revoked)
  values(target_user, responsible, trim(revocation_reason), trigger_kind, revoked_count);
  insert into public.audit_events(actor_id, action, resource_type, resource_id, result, reason, metadata)
  values(responsible, 'auth.sessions_revoked', 'profile', target_user, 'allowed', trim(revocation_reason),
    jsonb_build_object('trigger_type', trigger_kind, 'sessions_revoked', revoked_count, 'account_disabled', disable_account));
  return revoked_count;
end;
$$;

revoke all on function private.revoke_user_sessions(uuid,uuid,text,text,boolean) from public;
grant usage on schema private to service_role;
grant execute on function private.revoke_user_sessions(uuid,uuid,text,text,boolean) to service_role;

create or replace function public.revoke_user_access_sessions(
  target_user uuid,
  responsible uuid,
  revocation_reason text,
  trigger_kind text,
  disable_account boolean default false
)
returns integer
language sql
security invoker
set search_path = ''
as $$
  select private.revoke_user_sessions(target_user, responsible, revocation_reason, trigger_kind, disable_account);
$$;

revoke all on function public.revoke_user_access_sessions(uuid,uuid,text,text,boolean) from public, anon, authenticated;
grant execute on function public.revoke_user_access_sessions(uuid,uuid,text,text,boolean) to service_role;

-- Defense in depth for all user, academic, clinical and family records.
do $$
declare table_name text;
begin
  foreach table_name in array array[
    'profiles','user_roles','students','enrollments','teacher_assignments','psychologist_scope_assignments',
    'referrals','cases','case_assignments','session_records','appointments','intervention_plans',
    'intervention_objectives','assessment_applications','guardian_relationships','shared_recommendations',
    'case_status_history','case_transfers','emergency_access_requests','clinical_documents','consent_records',
    'document_versions','signature_requests','signature_challenges','electronic_signatures','document_receipts',
    'meeting_records','commitments','family_form_requests','family_form_responses','family_messages','data_exports',
    'session_revocations'
  ] loop
    execute format(
      'create policy %I on public.%I as restrictive for all to authenticated using (private.current_session_is_active()) with check (private.current_session_is_active())',
      table_name || '_active_session', table_name
    );
  end loop;
end $$;
