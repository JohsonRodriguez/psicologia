import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";

const allowedStatuses = ["under_review", "information_requested", "under_assessment", "closed"];

export async function PATCH(request: Request, context: { params: Promise<{ id: string }> }) {
  const { id } = await context.params;
  const supabase = await createServerSupabaseClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.json({ error: "Sesión requerida." }, { status: 401 });

  const { data: roles } = await supabase.from("user_roles").select("role").eq("user_id", user.id);
  if (!roles?.some(({ role }) => role === "psychologist" || role === "psychology_coordinator")) {
    return NextResponse.json({ error: "Acción reservada a Psicología." }, { status: 403 });
  }

  const body = await request.json().catch(() => null) as Record<string, unknown> | null;
  const status = typeof body?.status === "string" ? body.status : "";
  if (!allowedStatuses.includes(status)) return NextResponse.json({ error: "Estado no permitido." }, { status: 400 });

  const changes: { status: string; updated_at: string; closed_at?: string; closure_reason?: string } = { status, updated_at: new Date().toISOString() };
  if (status === "closed") {
    const reason = typeof body?.closureReason === "string" ? body.closureReason.trim() : "";
    if (reason.length < 10 || reason.length > 500) return NextResponse.json({ error: "Indica un motivo de cierre válido." }, { status: 400 });
    changes.closed_at = new Date().toISOString();
    changes.closure_reason = reason;
  }

  const { data: updated, error } = await supabase.from("referrals").update(changes).eq("id", id).select("id, status").maybeSingle();
  if (error) return NextResponse.json({ error: "No se pudo actualizar la derivación." }, { status: 400 });
  if (!updated) return NextResponse.json({ error: "La derivación no existe o está fuera de tu alcance." }, { status: 404 });
  return NextResponse.json({ ok: true, status: updated.status });
}
