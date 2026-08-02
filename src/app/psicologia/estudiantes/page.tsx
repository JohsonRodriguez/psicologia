import { PageTitle, StatCard } from "@/components/app-shell";
import { StudentsTable } from "@/components/students-table";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import type { StudentEnrollment } from "@/lib/referrals";

export default async function PsychologyStudentsPage() {
  const supabase = await createServerSupabaseClient();
  const { data } = await supabase.from("enrollments").select("id, education_level, grade, section, student:students(id, permanent_code, first_name, last_name, birth_date)").eq("active", true).order("grade").order("section");
  const enrollments = (data ?? []) as unknown as StudentEnrollment[];
  return <><PageTitle eyebrow="Psicología / Estudiantes" title="Estudiantes" description="Consulta únicamente estudiantes incluidos en tu alcance profesional vigente."/><section className="stats-grid"><StatCard icon="users" label="Estudiantes visibles" value={enrollments.length}/><StatCard icon="folder" label="Con matrícula activa" value={enrollments.length}/></section><StudentsTable enrollments={enrollments} scopeLabel="El alcance es aplicado por la base de datos y no puede ampliarse desde esta pantalla."/></>;
}
