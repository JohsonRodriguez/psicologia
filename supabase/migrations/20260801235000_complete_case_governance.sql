alter table public.case_transfers drop constraint if exists case_transfers_status_check;
alter table public.case_transfers
  add column if not exists transfer_scope text not null default 'expediente clínico completo' check(length(transfer_scope) between 5 and 500),
  add column if not exists approved_at timestamptz,
  add column if not exists received_at timestamptz,
  add constraint case_transfers_status_check check(status in('pending','approved_pending_receipt','accepted','rejected','cancelled'));

alter table public.emergency_access_requests
  add column if not exists urgency_category text,
  add column if not exists coordination_notified_at timestamptz,
  add column if not exists post_review_due_at timestamptz,
  add column if not exists reviewed_at timestamptz,
  add column if not exists review_note text;

create or replace function public.request_case_transfer(target_case uuid,to_email text,reason text,transfer_scope text)
returns uuid language plpgsql security definer set search_path='' as $$
declare current_id uuid;target_id uuid;tid uuid;
begin
 if not private.sensitive_role_has_aal2() then raise exception'MFA requerido';end if;
 select psychologist_id into current_id from public.case_assignments where case_id=target_case and responsibility='primary'and valid_until is null;
 if current_id is null or(current_id<>(select auth.uid())and not private.has_role('psychology_coordinator'))then raise exception'Solo el responsable puede solicitar transferencia';end if;
 if length(trim(reason))<10 or length(trim(transfer_scope))<5 then raise exception'Motivo y alcance obligatorios';end if;
 if exists(select 1 from public.case_transfers where case_id=target_case and status in('pending','approved_pending_receipt'))then raise exception'Ya existe una transferencia pendiente';end if;
 select p.id into target_id from public.profiles p join public.user_roles r on r.user_id=p.id where lower(p.email)=lower(trim(to_email))and r.role in('psychologist','psychology_coordinator')and p.active;
 if target_id is null or target_id=current_id then raise exception'Profesional destino inválido';end if;
 insert into public.case_transfers(case_id,from_professional,to_professional,requested_by,reason,transfer_scope)values(target_case,current_id,target_id,(select auth.uid()),trim(reason),trim(transfer_scope))returning id into tid;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,reason,metadata)values((select auth.uid()),'case.transfer_requested','case_transfer',tid,target_case,'allowed',trim(reason),jsonb_build_object('scope',trim(transfer_scope)));
 return tid;
end;$$;

create or replace function public.decide_case_transfer(target_transfer uuid,accept boolean,reason text default null)
returns void language plpgsql security definer set search_path='' as $$
declare t public.case_transfers%rowtype;
begin
 if not private.sensitive_role_has_aal2()or not private.has_role('psychology_coordinator')then raise exception'Coordinación y MFA requeridos';end if;
 select*into t from public.case_transfers where id=target_transfer and status='pending'for update;if not found then raise exception'Transferencia no disponible';end if;
 update public.case_transfers set status=case when accept then'approved_pending_receipt'else'rejected'end,authorized_by=(select auth.uid()),approved_at=case when accept then now()else null end,completed_at=case when accept then null else now()end where id=target_transfer;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,reason,metadata)values((select auth.uid()),'case.transfer_decided','case_transfer',t.id,t.case_id,'allowed',coalesce(nullif(trim(reason),''),t.reason),jsonb_build_object('accepted',accept));
end;$$;

create or replace function public.confirm_case_transfer_receipt(target_transfer uuid)
returns void language plpgsql security definer set search_path='' as $$
declare t public.case_transfers%rowtype;
begin
 if not private.sensitive_role_has_aal2()then raise exception'MFA requerido';end if;
 select*into t from public.case_transfers where id=target_transfer and status='approved_pending_receipt'for update;
 if not found or t.to_professional<>(select auth.uid())then raise exception'Transferencia no disponible para recepción';end if;
 update public.case_assignments set valid_until=now()where case_id=t.case_id and psychologist_id=t.from_professional and responsibility='primary'and valid_until is null;
 insert into public.case_assignments(case_id,psychologist_id,responsibility,assigned_by)values(t.case_id,t.to_professional,'primary',t.authorized_by);
 update public.case_transfers set status='accepted',received_at=now(),completed_at=now()where id=target_transfer;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,metadata)values((select auth.uid()),'case.transfer_received','case_transfer',t.id,t.case_id,'allowed',jsonb_build_object('previous_access_ended',true,'scope',t.transfer_scope));
end;$$;

create or replace function public.request_emergency_access(target_case uuid,reason text,urgency_category text,requested_until timestamptz)
returns uuid language plpgsql security definer set search_path='' as $$
declare rid uuid;
begin
 if not private.sensitive_role_has_aal2()or not private.has_role('psychologist')or requested_until<=now()or requested_until>now()+interval'24 hours'or length(trim(reason))<20 or urgency_category not in('continuidad_urgente','riesgo_inmediato','suplencia_imprevista','otro_justificado')then raise exception'Solicitud inválida';end if;
 if exists(select 1 from public.emergency_access_requests where case_id=target_case and requester_id=(select auth.uid())and status in('pending','approved')and coalesce(approved_until,requested_until)>now())then raise exception'Ya existe una solicitud vigente';end if;
 insert into public.emergency_access_requests(case_id,requester_id,reason,urgency_category,requested_until,coordination_notified_at)values(target_case,(select auth.uid()),trim(reason),urgency_category,requested_until,now())returning id into rid;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,reason,metadata)values((select auth.uid()),'emergency_access.requested','emergency_access',rid,target_case,'allowed',trim(reason),jsonb_build_object('category',urgency_category,'coordination_notified',true));return rid;
end;$$;

create or replace function public.decide_emergency_access(target_request uuid,accept boolean,approved_until timestamptz)
returns void language plpgsql security definer set search_path='' as $$
declare e public.emergency_access_requests%rowtype;
begin
 if not private.sensitive_role_has_aal2()or not private.has_role('psychology_coordinator')then raise exception'Coordinación y MFA requeridos';end if;
 select*into e from public.emergency_access_requests where id=target_request and status='pending'for update;if not found then raise exception'Solicitud no disponible';end if;
 if accept and(approved_until<=now()or approved_until>least(e.requested_until,now()+interval'24 hours'))then raise exception'Vigencia inválida';end if;
 update public.emergency_access_requests set status=case when accept then'approved'else'rejected'end,approved_by=(select auth.uid()),approved_until=case when accept then approved_until else null end,post_review_due_at=case when accept then approved_until+interval'2 days'else null end,decided_at=now()where id=target_request;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,reason,metadata)values((select auth.uid()),'emergency_access.decided','emergency_access',e.id,e.case_id,'allowed',e.reason,jsonb_build_object('accepted',accept,'approved_until',approved_until));
end;$$;

create or replace function public.review_emergency_access(target_request uuid,review_note text)
returns void language plpgsql security definer set search_path='' as $$
declare e public.emergency_access_requests%rowtype;
begin
 if not private.sensitive_role_has_aal2()or not private.has_role('psychology_coordinator')or length(trim(review_note))<20 then raise exception'Revisión inválida';end if;
 select*into e from public.emergency_access_requests where id=target_request and status='approved'and approved_until<=now()and reviewed_at is null for update;if not found then raise exception'Acceso no disponible para revisión';end if;
 update public.emergency_access_requests set status='expired',reviewed_at=now(),review_note=trim(review_note)where id=target_request;
 insert into public.audit_events(actor_id,action,resource_type,resource_id,case_id,result,reason)values((select auth.uid()),'emergency_access.reviewed','emergency_access',e.id,e.case_id,'allowed',trim(review_note));
end;$$;

revoke execute on function public.request_case_transfer(uuid,text,text),public.request_emergency_access(uuid,text,timestamptz)from authenticated;
revoke all on function public.request_case_transfer(uuid,text,text,text),public.confirm_case_transfer_receipt(uuid),public.request_emergency_access(uuid,text,text,timestamptz),public.review_emergency_access(uuid,text)from public;
grant execute on function public.request_case_transfer(uuid,text,text,text),public.confirm_case_transfer_receipt(uuid),public.request_emergency_access(uuid,text,text,timestamptz),public.review_emergency_access(uuid,text)to authenticated;
