import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export async function POST(request: Request) {
  const supabase = await createServerSupabaseClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.json({ error: "Sesión requerida." }, { status: 401 });
  const body = await request.json().catch(() => null) as Record<string, string | null> | null;
  if (!body?.studentId || !body.startsAt || !body.endsAt || !body.type || !body.location) {
    return NextResponse.json({ error: "Datos incompletos." }, { status: 400 });
  }
  const participantLabels = String(body.participants ?? "")
    .split(",")
    .map((value) => value.trim())
    .filter((value) => value.length >= 2)
    .slice(0, 10);
  const { data, error } = await supabase.rpc("create_appointment", {
    target_student: body.studentId,
    target_case: body.caseId || null,
    starts_at: body.startsAt,
    ends_at: body.endsAt,
    appointment_type: body.type,
    location: body.location,
    objective: body.objective || null,
  });
  if (error) return NextResponse.json({ error: error.message }, { status: 400 });
  for (const label of participantLabels) {
    const { error: participantError } = await supabase.rpc("add_appointment_participant", {
      target_appointment: data,
      participant_type: "other",
      display_label: label,
      participant_email: null,
    });
    if (participantError) {
      return NextResponse.json({ id: data, warning: "La cita se creó, pero un participante adicional no pudo registrarse." }, { status: 201 });
    }
  }
  return NextResponse.json({ id: data }, { status: 201 });
}
