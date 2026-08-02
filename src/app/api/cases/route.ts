import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export async function POST(request: Request) {
  const supabase = await createServerSupabaseClient();
  const body = await request.json().catch(()=>null) as { referralId?: string; openingReason?: string } | null;
  if (!body?.referralId || !body.openingReason) return NextResponse.json({ error: "Datos incompletos." }, { status: 400 });
  const { data, error } = await supabase.rpc("convert_referral_to_case", { target_referral: body.referralId, opening_reason: body.openingReason });
  if (error) return NextResponse.json({ error: error.message }, { status: 400 });
  return NextResponse.json({ caseId: data }, { status: 201 });
}
