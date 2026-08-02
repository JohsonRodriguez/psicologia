create or replace function public.get_institutional_report(date_from date,date_to date,min_group integer default 5)
returns jsonb language plpgsql stable security definer set search_path = '' as $$declare total_students integer;is_suppressed boolean;result jsonb;begin
 if not private.sensitive_role_has_aal2()or not(private.has_role('psychologist')or private.has_role('psychology_coordinator')or private.has_role('director'))then raise exception'Acceso a reportes denegado';end if;
 if date_to<date_from or min_group<5 then raise exception'Parámetros inválidos';end if;
 select count(distinct c.student_id)into total_students from public.session_records sr join public.cases c on c.id=sr.case_id where sr.occurred_at::date between date_from and date_to;
 is_suppressed:=total_students<min_group;
 result=jsonb_build_object('from',date_from,'to',date_to,'minimum_group',min_group,'students_attended',case when is_suppressed then null else total_students end,'suppressed',is_suppressed,'sessions',case when is_suppressed then null else(select count(*)from public.session_records where occurred_at::date between date_from and date_to)end,'referrals',case when is_suppressed then null else(select count(*)from public.referrals where submitted_at::date between date_from and date_to)end,'cases_opened',case when is_suppressed then null else(select count(*)from public.cases where opened_at::date between date_from and date_to)end,'cases_closed',case when is_suppressed then null else(select count(*)from public.cases where closed_at::date between date_from and date_to)end,'appointments',case when is_suppressed then null else(select count(*)from public.appointments where starts_at::date between date_from and date_to)end);return result;
end;$$;

create table public.data_exports(id uuid primary key default gen_random_uuid(),actor_id uuid not null references public.profiles(id),purpose text not null check(length(purpose)between 10 and 1000),format text not null,watermark text not null,filters jsonb not null default'{}',generated_at timestamptz not null default now(),expires_at timestamptz not null,revoked_at timestamptz);
alter table public.data_exports enable row level security;
create policy exports_owner_or_coordinator on public.data_exports for select to authenticated using(actor_id=(select auth.uid())or private.has_role('psychology_coordinator'));
grant select on public.data_exports to authenticated;
create or replace function public.log_report_export(date_from date,date_to date,format text,purpose text,expires_at timestamptz)
returns uuid language plpgsql security definer set search_path = '' as $$declare export_id uuid;mark text;begin
 if not private.sensitive_role_has_aal2()or not(private.has_role('psychologist')or private.has_role('psychology_coordinator')or private.has_role('director'))then raise exception'Acceso denegado';end if;
 if length(trim(purpose))<10 or expires_at<=now()or expires_at>now()+interval'7 days'then raise exception'Finalidad o vencimiento inválido';end if;
 mark:='CONFIDENCIAL · LORD BYRON SCHOOL · '||coalesce((select email from public.profiles where id=(select auth.uid())),'usuario')||' · '||to_char(now()at time zone'UTC','YYYY-MM-DD HH24:MI UTC');
 insert into public.data_exports(actor_id,purpose,format,watermark,filters,expires_at)values((select auth.uid()),trim(purpose),lower(format),mark,jsonb_build_object('from',date_from,'to',date_to),expires_at)returning id into export_id;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,result,reason,metadata)values((select auth.uid()),'report.exported','data_export',export_id,'allowed',trim(purpose),jsonb_build_object('from',date_from,'to',date_to,'format',format,'expires_at',expires_at,'watermark',mark));return export_id;
end;$$;
revoke execute on function public.log_report_export(date,date,text,text)from authenticated;
revoke all on function public.log_report_export(date,date,text,text,timestamptz)from public;grant execute on function public.log_report_export(date,date,text,text,timestamptz)to authenticated;
