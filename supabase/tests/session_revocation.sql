\set ON_ERROR_STOP on
begin;
create temp table revocation_fixture(target uuid, actor uuid, before_count integer);
insert into revocation_fixture
select p.id,p.id,(select count(*) from auth.sessions where user_id=p.id)
from public.profiles p where p.email='jrodriguez@byron.edu.pe';
grant select on revocation_fixture to service_role;
set local role service_role;
select public.revoke_user_access_sessions(target,actor,'Prueba transaccional de revocación de seguridad','risk_detected',false)
from revocation_fixture;
reset role;
do $$begin
 if exists(select 1 from auth.sessions where user_id=(select target from revocation_fixture))then
   raise exception 'Sessions were not revoked';
 end if;
 if not exists(select 1 from public.session_revocations where target_user_id=(select target from revocation_fixture))then
   raise exception 'Revocation audit was not recorded';
 end if;
end $$;
rollback;
\echo SESSION_REVOCATION_OK
