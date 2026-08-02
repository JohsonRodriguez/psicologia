import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export async function POST(request: Request, context: { params: Promise<{ id: string }> }) {
  const { id } = await context.params;
  const supabase = await createServerSupabaseClient();
  const body = await request.json().catch(()=>null) as { enrollmentId?: string; occurredAt?: string; sessionType?: string; summary?: string; participants?: string[]; result?: string; nextStep?: string } | null;
  if (!body?.enrollmentId || !body.occurredAt || !body.sessionType || !body.summary || !body.result || !body.participants?.length) return NextResponse.json({ error: "Datos incompletos." }, { status: 400 });
  const participants=[...new Set(body.participants.map(item=>item.trim()).filter(Boolean))].slice(0,20);
  if(!participants.length)return NextResponse.json({error:"Registra al menos un participante."},{status:400});
  const { data, error } = await supabase.rpc("register_case_session", { target_case: id, target_enrollment: body.enrollmentId, occurred_at: body.occurredAt, session_type: body.sessionType, confidential_summary: body.summary, participants, result:body.result, next_step: body.nextStep ?? null });
  if (error) return NextResponse.json({ error: error.message }, { status: 400 });
  return NextResponse.json({ sessionId: data }, { status: 201 });
}
