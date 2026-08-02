import { PageTitle, StatCard } from "@/components/app-shell";
import { ReferralWorkbench } from "@/components/referral-workbench";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import type { ReferralItem } from "@/lib/referrals";

export default async function ReferralsPage() {
  const supabase = await createServerSupabaseClient();
  const { data } = await supabase.from("referrals").select("id, observed_reason, frequency, observed_impact, previous_actions, priority, status, submitted_at, student:students(id, permanent_code, first_name, last_name, birth_date), enrollment:enrollments(education_level, grade, section)").order("submitted_at", { ascending: false });
  const referrals = (data ?? []) as unknown as ReferralItem[];
  const count = (status: string) => referrals.filter((item)=>item.status === status).length;
  return <><PageTitle eyebrow="Derivaciones / Bandeja de solicitudes" title="Sistema de derivaciones" description="Recibe, evalúa y da seguimiento a solicitudes autorizadas."/><section className="stats-grid"><StatCard icon="referral" label="Nuevas" value={count("submitted")}/><StatCard icon="search" label="En revisión" value={count("under_review") + count("under_assessment")}/><StatCard icon="clipboard" label="Esperando información" value={count("information_requested")}/><StatCard icon="shield" label="Convertidas en caso" value={count("converted_to_case")}/></section><ReferralWorkbench referrals={referrals}/></>;
}
