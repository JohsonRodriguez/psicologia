\set ON_ERROR_STOP on
\pset pager off
select p.proname,pg_get_function_identity_arguments(p.oid) args,pg_get_function_result(p.oid) result,
 coalesce(array_to_string(p.proargmodes,','),'') modes
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public'and p.prosecdef order by p.proname;
select c.relname from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'and c.relkind in('r','p')and not c.relrowsecurity order by c.relname;
select routine_name,grantee from information_schema.routine_privileges
where specific_schema='public'and grantee in('PUBLIC','anon')order by routine_name,grantee;
