\set ON_ERROR_STOP on
begin;
create temp table audit_fixture(user_id uuid,session_id uuid,event_id bigint);
insert into audit_fixture(user_id,session_id) select id,gen_random_uuid() from public.profiles where email='jrodriguez@byron.edu.pe';
insert into auth.sessions(id,user_id,created_at,updated_at,aal)select session_id,user_id,now(),now(),'aal2'from audit_fixture;
grant select,update on audit_fixture to authenticated;
set local role authenticated;
select set_config('request.jwt.claims',jsonb_build_object('sub',(select user_id from audit_fixture),'role','authenticated','aal','aal2','session_id',(select session_id from audit_fixture))::text,true);
select public.record_audit_log_access();
reset role;
update audit_fixture set event_id=(select max(id)from public.audit_events where actor_id=(select user_id from audit_fixture)and action='audit_log.read');
do $$declare e public.audit_events%rowtype;blocked boolean=false;begin
 select*into e from public.audit_events where id=(select event_id from audit_fixture);
 if e.session_id is distinct from(select session_id from audit_fixture)or not('psychologist'=any(e.effective_roles))then raise exception'Audit context was not enriched';end if;
 begin update public.audit_events set reason='mutation attempt'where id=e.id;exception when others then blocked=true;end;
 if not blocked then raise exception'Audit event mutation was not blocked';end if;
end $$;
rollback;
\echo AUDIT_INTEGRITY_OK
