import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export async function POST(request: Request) {
  const body = await request.json().catch(() => null) as {
    startsAt?: string;
    endsAt?: string;
    type?: string;
    title?: string;
  } | null;
  if (!body?.startsAt || !body.endsAt || !body.type || !body.title) {
    return NextResponse.json({ error: "Datos incompletos." }, { status: 400 });
  }
  const startsAt = new Date(body.startsAt);
  const endsAt = new Date(body.endsAt);
  if (Number.isNaN(startsAt.getTime()) || Number.isNaN(endsAt.getTime()) || endsAt <= startsAt) {
    return NextResponse.json({ error: "Periodo inválido." }, { status: 400 });
  }
  const supabase = await createServerSupabaseClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.json({ error: "Sesión requerida." }, { status: 401 });
  const { data, error } = await supabase.rpc("create_availability_block", {
    starts_at: startsAt.toISOString(),
    ends_at: endsAt.toISOString(),
    block_type: body.type,
    title: body.title.trim(),
  });
  if (error) return NextResponse.json({ error: error.message }, { status: 400 });
  return NextResponse.json({ id: data }, { status: 201 });
}

export async function DELETE(request: Request) {
  const body = await request.json().catch(() => null) as { id?: string; reason?: string } | null;
  if (!body?.id || !body.reason || body.reason.trim().length < 5) {
    return NextResponse.json({ error: "Bloqueo y motivo requeridos." }, { status: 400 });
  }
  const supabase = await createServerSupabaseClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.json({ error: "Sesión requerida." }, { status: 401 });
  const { error } = await supabase.rpc("delete_availability_block", {
    target_block: body.id,
    reason: body.reason.trim(),
  });
  if (error) return NextResponse.json({ error: error.message }, { status: 400 });
  return NextResponse.json({ ok: true });
}
