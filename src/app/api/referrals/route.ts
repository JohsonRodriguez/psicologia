import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";

const allowedFrequencies = ["Una vez", "Semanal", "Varias veces por semana", "Diaria"];
const allowedImpacts = ["Académico", "Social", "Convivencia", "Asistencia"];

export async function POST(request: Request) {
  const supabase = await createServerSupabaseClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.json({ error: "Sesión requerida." }, { status: 401 });

  const { data: role } = await supabase.from("user_roles").select("role").eq("user_id", user.id).eq("role", "teacher").maybeSingle();
  if (!role) return NextResponse.json({ error: "Solo los docentes pueden crear derivaciones." }, { status: 403 });

  const body = await request.json().catch(() => null) as Record<string, unknown> | null;
  const enrollmentId = typeof body?.enrollmentId === "string" ? body.enrollmentId : "";
  const observedReason = typeof body?.observedReason === "string" ? body.observedReason.trim() : "";
  const frequency = typeof body?.frequency === "string" ? body.frequency : "";
  const observedImpact = typeof body?.observedImpact === "string" ? body.observedImpact : "";
  const previousActions = typeof body?.previousActions === "string" ? body.previousActions.trim() : "";

  if (!enrollmentId || observedReason.length < 20 || observedReason.length > 2000 || !allowedFrequencies.includes(frequency) || !allowedImpacts.includes(observedImpact) || previousActions.length > 600) {
    return NextResponse.json({ error: "Revisa los datos obligatorios de la derivación." }, { status: 400 });
  }

  const { data: enrollment } = await supabase.from("enrollments").select("id, student_id").eq("id", enrollmentId).eq("active", true).maybeSingle();
  if (!enrollment) return NextResponse.json({ error: "El estudiante no pertenece a tus asignaciones vigentes." }, { status: 403 });

  const { data, error } = await supabase.from("referrals").insert({
    student_id: enrollment.student_id,
    enrollment_id: enrollment.id,
    created_by: user.id,
    observed_reason: observedReason,
    frequency,
    observed_impact: observedImpact,
    previous_actions: previousActions || null,
    priority: "medium",
    status: "submitted",
  }).select("id").single();

  if (error) return NextResponse.json({ error: "No se pudo registrar la derivación." }, { status: 400 });
  return NextResponse.json({ id: data.id }, { status: 201 });
}
