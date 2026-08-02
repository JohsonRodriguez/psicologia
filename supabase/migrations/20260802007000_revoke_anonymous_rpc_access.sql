revoke execute on all functions in schema public from public,anon;
alter default privileges for role postgres in schema public revoke execute on functions from public,anon;

-- Preserve only the server-only revocation endpoint and the explicit grants to
-- authenticated already declared by each prior migration.
revoke all on function public.revoke_user_access_sessions(uuid,uuid,text,text,boolean) from public,anon,authenticated;
grant execute on function public.revoke_user_access_sessions(uuid,uuid,text,text,boolean) to service_role;
