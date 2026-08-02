alter table public.audit_events add column effective_roles public.app_role[] not null default '{}';
alter table public.audit_events add column session_id uuid;
alter table public.audit_events add column ip_address inet;
alter table public.audit_events add column user_agent text;

create or replace function private.enrich_audit_context()
returns trigger language plpgsql security definer set search_path = '' as $$
declare headers jsonb; forwarded text;
begin
 if new.actor_id is null then new.actor_id=(select auth.uid()); end if;
 if coalesce(array_length(new.effective_roles,1),0)=0 and new.actor_id is not null then
  select coalesce(array_agg(ur.role order by ur.role::text),'{}'::public.app_role[]) into new.effective_roles
  from public.user_roles ur where ur.user_id=new.actor_id and ur.valid_from<=now() and(ur.valid_until is null or ur.valid_until>now());
 end if;
 if new.session_id is null then
  begin new.session_id=nullif((select auth.jwt()->>'session_id'),'')::uuid; exception when others then new.session_id=null; end;
 end if;
 begin headers=coalesce(nullif(current_setting('request.headers',true),'')::jsonb,'{}'::jsonb); exception when others then headers='{}'::jsonb; end;
 if new.user_agent is null then new.user_agent=nullif(left(headers->>'user-agent',1000),''); end if;
 if new.ip_address is null then
  forwarded=split_part(coalesce(headers->>'x-forwarded-for',headers->>'x-real-ip',''),',',1);
  begin new.ip_address=nullif(trim(forwarded),'')::inet; exception when others then new.ip_address=null; end;
 end if;
 return new;
end; $$;
revoke all on function private.enrich_audit_context() from public;
drop trigger if exists audit_events_enrich_context on public.audit_events;
create trigger audit_events_enrich_context before insert on public.audit_events for each row execute function private.enrich_audit_context();

create or replace function private.reject_audit_mutation()
returns trigger language plpgsql set search_path = '' as $$ begin raise exception 'Los eventos de auditoría son inmutables'; end; $$;
revoke all on function private.reject_audit_mutation() from public;
create trigger audit_events_immutable before update or delete on public.audit_events for each row execute function private.reject_audit_mutation();
revoke update,delete,truncate on public.audit_events from public,anon,authenticated,service_role;

create or replace function private.record_audit_log_access()
returns void language plpgsql security definer set search_path = '' as $$
begin
 if (select auth.uid()) is null or not private.current_session_is_active() then raise exception 'Sesión no autorizada'; end if;
 insert into public.audit_events(actor_id,action,resource_type,result,metadata)
 values((select auth.uid()),'audit_log.read','audit_log','allowed',jsonb_build_object('scope',case when private.has_role('psychology_coordinator')then'coordinator'else'own'end));
end; $$;
revoke all on function private.record_audit_log_access() from public;
grant execute on function private.record_audit_log_access() to authenticated;
create or replace function public.record_audit_log_access()
returns void language sql security invoker set search_path = '' as $$ select private.record_audit_log_access(); $$;
revoke all on function public.record_audit_log_access() from public,anon;
grant execute on function public.record_audit_log_access() to authenticated;
