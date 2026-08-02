-- Move every privileged implementation out of the Data API schema while
-- preserving the public RPC contract through SECURITY INVOKER wrappers.
do $migration$
declare
 f record;call_args text;wrapper_body text;wrapper_signature text;
begin
 for f in
  select p.oid,p.proname,p.pronargs,p.proretset,
   pg_get_function_identity_arguments(p.oid)identity_args,
   pg_get_function_result(p.oid)result_type,
   has_function_privilege('authenticated',p.oid,'EXECUTE')auth_exec,
   has_function_privilege('service_role',p.oid,'EXECUTE')service_exec
  from pg_proc p join pg_namespace n on n.oid=p.pronamespace
  where n.nspname='public'and p.prosecdef and p.prokind='f'
  order by p.oid
 loop
  select coalesce(string_agg(format('$%s',i),',' order by i),'')into call_args from generate_series(1,f.pronargs)i;
  execute format('alter function public.%I(%s) set schema private',f.proname,f.identity_args);
  if f.proretset then wrapper_body=format('select * from private.%I(%s)',f.proname,call_args);
  else wrapper_body=format('select private.%I(%s)',f.proname,call_args);end if;
  execute format('create function public.%I(%s) returns %s language sql security invoker set search_path = '''' as %L',f.proname,f.identity_args,f.result_type,wrapper_body);
  wrapper_signature=format('public.%I(%s)',f.proname,f.identity_args);
  execute format('revoke all on function %s from public,anon',wrapper_signature);
  execute format('revoke all on function private.%I(%s) from public,anon',f.proname,f.identity_args);
  if f.auth_exec then
   execute format('grant execute on function private.%I(%s) to authenticated',f.proname,f.identity_args);
   execute format('grant execute on function %s to authenticated',wrapper_signature);
  end if;
  if f.service_exec then
   execute format('grant execute on function private.%I(%s) to service_role',f.proname,f.identity_args);
   execute format('grant execute on function %s to service_role',wrapper_signature);
  end if;
 end loop;
 if exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public'and p.prosecdef)then raise exception'Privileged function remained in public';end if;
end $migration$;
