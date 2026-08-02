import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export async function GET(request: Request) {
  const url = new URL(request.url);
  const from = url.searchParams.get("from");
  const to = url.searchParams.get("to");
  const purpose = url.searchParams.get("purpose");
  if (!from || !to || !purpose) return NextResponse.json({ error: "Periodo y finalidad requeridos." }, { status: 400 });

  const supabase = await createServerSupabaseClient();
  const { data, error } = await supabase.rpc("get_institutional_report", { date_from: from, date_to: to, min_group: 5 });
  if (error) return NextResponse.json({ error: error.message }, { status: 403 });
  const expiresAt = new Date(Date.now()+24*60*60*1000).toISOString();
  const { data: exportId, error: logError } = await supabase.rpc("log_report_export", { date_from: from, date_to: to, format: "csv", purpose, expires_at: expiresAt });
  if (logError) return NextResponse.json({ error: logError.message }, { status: 400 });

  const report = data as Record<string, unknown>;
  const identity = await supabase.auth.getUser();
  const watermark = `CONFIDENCIAL · LORD BYRON SCHOOL · ${identity.data.user?.email??"usuario"} · ${new Date().toISOString()}`;
  const csv = Object.entries(report).map(([key, value]) => `${key},${value ?? "SUPRIMIDO"}`).join("\n");
  return new NextResponse(`marca_de_agua,"${watermark}"\nexportacion_id,${exportId}\nfinalidad,"${purpose.replaceAll('"','""')}"\nvigencia_hasta,${expiresAt}\nindicador,valor\n${csv}`, {
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": `attachment; filename="reporte-bienestar-${from}-${to}.csv"`,
      "Cache-Control": "no-store",
    },
  });
}
