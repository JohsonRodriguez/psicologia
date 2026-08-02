import { AdministrationManager } from "@/components/administration-manager";
import { UserAccessControls } from "@/components/user-access-controls";
import { requireAnyRole } from "@/lib/auth";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export default async function AdministrationPage() {
  const identity = await requireAnyRole(["school_admin", "technical_admin"]);
  const supabase = await createServerSupabaseClient();
  const [{ data: profiles }, { data: enrollments }, { data: years }, { data: sections }] = await Promise.all([
    supabase.from("profiles").select("id,display_name,email,active").order("display_name"),
    supabase.from("enrollments").select("id,education_level,grade,section,student:students(id,first_name,last_name,permanent_code)").eq("active", true),
    supabase.from("academic_years").select("id,year,active,starts_on,ends_on").order("year", { ascending: false }),
    supabase.from("sections").select("name,grade:grades(name,level:education_levels(name))").eq("active",true).order("name"),
  ]);
  const students = (enrollments ?? []).map((enrollment) => {
    const student = enrollment.student as unknown as { id: string; first_name: string; last_name: string };
    return { id: student.id, name: `${student.first_name} ${student.last_name}`, grade: `${enrollment.grade} ${enrollment.section}` };
  });
  const groups=(sections??[]).map(section=>{const grade=section.grade as unknown as{name:string;level:{name:string}};return{level:grade.level.name,grade:grade.name,section:section.name}});
  return <main className="portal-placeholder"><section>
    <div className="page-title"><div><p className="eyebrow">Administración escolar</p><h1>Gestión institucional</h1><p>{identity.user.email} · Sin acceso a contenido psicológico</p></div><form action="/auth/sign-out" method="post"><button className="button secondary">Cerrar sesión</button></form></div>
    <div className="protection-banner"><strong>Separación administrativa:</strong>&nbsp; esta cuenta gestiona estructura, identidades y relaciones, pero no expedientes ni notas clínicas.</div>
    <section className="stats-grid"><article className="stat-card"><div><small>Usuarios</small><strong>{profiles?.length ?? 0}</strong></div></article><article className="stat-card"><div><small>Matrículas activas</small><strong>{enrollments?.length ?? 0}</strong></div></article><article className="stat-card"><div><small>Año activo</small><strong>{years?.find((year) => year.active)?.year ?? "—"}</strong></div></article></section>
    <AdministrationManager students={students} groups={groups} years={years ?? []} />
    <section className="card"><h2>Usuarios registrados</h2><div className="table-wrap"><table><thead><tr><th>Nombre</th><th>Correo</th><th>Estado</th><th>Seguridad</th></tr></thead><tbody>{(profiles ?? []).map((profile) => <tr key={profile.id}><td>{profile.display_name}</td><td>{profile.email}</td><td><span className="badge">{profile.active ? "Activo" : "Inactivo"}</span></td><td>{profile.id !== identity.user.id && profile.active ? <UserAccessControls userId={profile.id} /> : "—"}</td></tr>)}</tbody></table></div></section>
  </section></main>;
}
