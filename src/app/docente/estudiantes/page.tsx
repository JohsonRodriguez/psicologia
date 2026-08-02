import { PageTitle, StatCard } from "@/components/app-shell";
import { StudentsTable } from "@/components/students-table";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import type { StudentEnrollment } from "@/lib/referrals";

export default async function TeacherStudentsPage() {
  const supabase = await createServerSupabaseClient();
  const { data } = await supabase.from("enrollments").select("id, education_level, grade, section, student:students(id, permanent_code, first_name, last_name, birth_date)").eq("active", true).order("grade").order("section");
  const enrollments = (data ?? []) as unknown as StudentEnrollment[];
  return <><PageTitle eyebrow="Portal docente / Mis estudiantes" title="Mis estudiantes" description="Solo se muestran estudiantes de tus grados y secciones asignados."/><section className="stats-grid"><StatCard icon="users" label="Estudiantes asignados" value={enrollments.length}/><StatCard icon="shield" label="Acceso pedagógico" value="Protegido"/></section><StudentsTable enrollments={enrollments} scopeLabel="No incluye expedientes, notas clínicas ni evaluaciones psicológicas."/></>;
}
