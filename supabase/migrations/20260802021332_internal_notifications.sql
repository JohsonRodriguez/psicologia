create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  category text not null check (category in ('referral','appointment','recommendation','signature','security','system')),
  title text not null check (length(trim(title)) between 3 and 120),
  body text not null check (length(trim(body)) between 3 and 500),
  action_path text check (action_path is null or action_path ~ '^/[a-z0-9/_-]*$'),
  read_at timestamptz,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '90 days'
);

create index notifications_recipient_unread_idx on public.notifications(recipient_id,created_at desc) where read_at is null;
alter table public.notifications enable row level security;
create policy notifications_recipient_read on public.notifications for select to authenticated using(recipient_id=(select auth.uid()));
create policy notifications_active_session on public.notifications as restrictive for all to authenticated using(private.current_session_is_active())with check(private.current_session_is_active());
grant select on public.notifications to authenticated;

create or replace function private.mark_notification_read(target_notification uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not private.current_session_is_active() then raise exception'Sesión no autorizada';end if;
 update public.notifications set read_at=coalesce(read_at,now()) where id=target_notification and recipient_id=(select auth.uid());
 if not found then raise exception'Notificación no disponible';end if;
end;$$;

create function public.mark_notification_read(target_notification uuid)
returns void language sql security invoker set search_path='' as $$select private.mark_notification_read(target_notification);$$;
revoke all on function private.mark_notification_read(uuid),public.mark_notification_read(uuid)from public,anon;
grant execute on function private.mark_notification_read(uuid),public.mark_notification_read(uuid)to authenticated;

create or replace function private.notify_safe_events()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_table_name='signature_requests' then
  insert into public.notifications(recipient_id,category,title,body,action_path,expires_at)
  values(new.recipient_guardian_id,'signature','Firma pendiente','Tienes una nueva solicitud de firma disponible.','/familia/firmas',new.expires_at);
 elsif tg_table_name='shared_recommendations' then
  if new.audience='guardian' then
   insert into public.notifications(recipient_id,category,title,body,action_path)
   select distinct g.guardian_id,'recommendation','Nueva recomendación','El colegio compartió una nueva recomendación autorizada.','/familia'
   from public.guardian_relationships g where g.student_id=new.student_id and g.verified_at is not null and g.valid_from<=now()and(g.valid_until is null or g.valid_until>now());
  else
   insert into public.notifications(recipient_id,category,title,body,action_path)
   select distinct ta.teacher_id,'recommendation','Nueva recomendación','Psicología compartió una recomendación pedagógica autorizada.','/docente'
   from public.enrollments e join public.teacher_assignments ta on ta.academic_year_id=e.academic_year_id and ta.education_level=e.education_level and ta.grade=e.grade and ta.section=e.section
   where e.student_id=new.student_id and e.active and ta.valid_from<=now()and(ta.valid_until is null or ta.valid_until>now());
  end if;
 elsif tg_table_name='referrals' then
  if old.status is distinct from new.status then
   insert into public.notifications(recipient_id,category,title,body,action_path)
   values(new.created_by,'referral','Derivación actualizada','Hay una actualización en una derivación que enviaste.','/docente');
  end if;
 elsif tg_table_name='appointments' then
  insert into public.notifications(recipient_id,category,title,body,action_path)
  select distinct g.guardian_id,'appointment','Cita registrada','Hay una cita disponible para consultar en el portal familiar.','/familia'
  from public.guardian_relationships g where g.student_id=new.student_id and g.verified_at is not null and g.valid_from<=now()and(g.valid_until is null or g.valid_until>now());
 end if;
 return new;
end;$$;
revoke all on function private.notify_safe_events()from public,anon,authenticated;

create trigger notify_signature_request after insert on public.signature_requests for each row execute function private.notify_safe_events();
create trigger notify_shared_recommendation after insert on public.shared_recommendations for each row execute function private.notify_safe_events();
create trigger notify_referral_status after update of status on public.referrals for each row execute function private.notify_safe_events();
create trigger notify_appointment after insert on public.appointments for each row execute function private.notify_safe_events();
