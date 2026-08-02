-- Cada identidad puede leer únicamente sus propios roles vigentes.
-- Los roles continúan siendo administrados por el servidor/colegio.

grant select on public.user_roles to authenticated;

create policy user_roles_read_self
on public.user_roles
for select
to authenticated
using (
  user_id = (select auth.uid())
  and valid_from <= now()
  and (valid_until is null or valid_until > now())
);
