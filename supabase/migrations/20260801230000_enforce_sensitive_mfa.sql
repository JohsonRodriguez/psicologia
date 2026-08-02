-- Defense in depth: sensitive institutional roles must use an AAL2 session.
create or replace function private.sensitive_role_has_aal2()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select
    not exists (
      select 1
      from public.user_roles ur
      where ur.user_id = (select auth.uid())
        and ur.role in ('psychologist', 'psychology_coordinator', 'director', 'school_admin', 'technical_admin')
    )
    or coalesce((select auth.jwt() ->> 'aal'), 'aal1') = 'aal2';
$$;

revoke all on function private.sensitive_role_has_aal2() from public;
grant execute on function private.sensitive_role_has_aal2() to authenticated;

-- Restrictive policies are combined with every existing permissive business policy.
create policy referrals_sensitive_mfa on public.referrals as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy cases_sensitive_mfa on public.cases as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy assignments_sensitive_mfa on public.case_assignments as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy sessions_sensitive_mfa on public.session_records as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy appointments_sensitive_mfa on public.appointments as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy plans_sensitive_mfa on public.intervention_plans as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy objectives_sensitive_mfa on public.intervention_objectives as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy assessments_sensitive_mfa on public.assessment_applications as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy documents_sensitive_mfa on public.clinical_documents as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy consents_sensitive_mfa on public.consent_records as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy history_sensitive_mfa on public.case_status_history as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy transfers_sensitive_mfa on public.case_transfers as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());
create policy emergency_sensitive_mfa on public.emergency_access_requests as restrictive for all to authenticated
using (private.sensitive_role_has_aal2()) with check (private.sensitive_role_has_aal2());

