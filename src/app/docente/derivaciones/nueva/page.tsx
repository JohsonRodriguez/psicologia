import { PageTitle } from "@/components/app-shell";
import { ReferralForm } from "@/components/referral-form";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import type { StudentEnrollment } from "@/lib/referrals";

export default async function NewReferralPage() {
  const supabase = await createServerSupabaseClient();
  const { data } = await supabase.from("enrollments").select("id, education_level, grade, section, student:students(id, permanent_code, first_name, last_name, birth_date)").eq("active", true).order("grade").order("section");
  const enrollments = (data ?? []) as unknown as StudentEnrollment[];
  return <><PageTitle eyebrow="Derivaciones / Nueva solicitud" title="Nueva derivación" description="Registra hechos observables para solicitar la revisión del equipo de Psicología."/><div className="form-layout"><ReferralForm enrollments={enrollments}/><aside className="card guidance"><h2>Antes de enviar</h2><ol><li>Describe conductas observables.</li><li>Evita diagnósticos o etiquetas.</li><li>Indica frecuencia e impacto.</li><li>Incluye las estrategias ya aplicadas.</li></ol><p>La familia no verá este texto automáticamente. Psicología decidirá qué información corresponde compartir.</p></aside></div></>;
}
