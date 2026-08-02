import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import { createSupabaseAdmin } from "@/lib/supabase/admin";

const googleRoles = ["psychologist", "psychology_coordinator", "teacher"];
const passwordRoles = ["guardian", "school_admin", "technical_admin"];
const allowed = [...googleRoles, ...passwordRoles];

async function requireAdministrator() {
  const session = await createServerSupabaseClient();
  const { data: { user } } = await session.auth.getUser();
  if (!user) return { error: NextResponse.json({ error: "Sesión requerida." }, { status: 401 }) };
  const { data: roles } = await session.from("user_roles").select("role").eq("user_id", user.id);
  if (!roles?.some((item) => item.role === "school_admin" || item.role === "technical_admin")) {
    return { error: NextResponse.json({ error: "Acceso administrativo requerido." }, { status: 403 }) };
  }
  return { user };
}

export async function POST(request: Request) {
  const identity = await requireAdministrator();
  if ("error" in identity) return identity.error;
  const body = await request.json().catch(() => null) as Record<string, string> | null;
  if (!body?.email || !body.name || !body.role || !allowed.includes(body.role)) return NextResponse.json({ error: "Datos inválidos." }, { status: 400 });
  if (passwordRoles.includes(body.role) && (body.password?.length ?? 0) < 10) return NextResponse.json({ error: "La contraseña temporal debe tener al menos 10 caracteres." }, { status: 400 });
  let admin;
  try { admin = createSupabaseAdmin(); } catch (error) { return NextResponse.json({ error: (error as Error).message }, { status: 503 }); }
  const { data, error } = await admin.auth.admin.createUser({ email: body.email, email_confirm: true, password: passwordRoles.includes(body.role) ? body.password : undefined, user_metadata: { display_name: body.name } });
  if (error || !data.user) return NextResponse.json({ error: error?.message ?? "No se pudo crear el usuario." }, { status: 400 });
  const uid = data.user.id;
  const { error: profileError } = await admin.from("profiles").insert({ id: uid, display_name: body.name, email: body.email.toLowerCase(), active: true });
  const { error: roleError } = profileError ? { error: profileError } : await admin.from("user_roles").insert({ user_id: uid, role: body.role, granted_by: identity.user.id });
  if (roleError) { await admin.auth.admin.deleteUser(uid); return NextResponse.json({ error: "No se pudo asignar el perfil y se revirtió el alta." }, { status: 400 }); }
  return NextResponse.json({ id: uid, method: googleRoles.includes(body.role) ? "google" : "password" }, { status: 201 });
}

export async function PATCH(request: Request) {
  const identity = await requireAdministrator();
  if ("error" in identity) return identity.error;
  const body = await request.json().catch(() => null) as { userId?: string; reason?: string; action?: string } | null;
  if (!body?.userId || body.userId === identity.user.id || (body.reason?.trim().length ?? 0) < 10 || !["disable", "revoke_sessions"].includes(body.action ?? "")) return NextResponse.json({ error: "Solicitud inválida. Indica un motivo de al menos 10 caracteres." }, { status: 400 });
  let admin;
  try { admin = createSupabaseAdmin(); } catch (error) { return NextResponse.json({ error: (error as Error).message }, { status: 503 }); }
  const { data, error } = await admin.rpc("revoke_user_access_sessions", { target_user: body.userId, responsible: identity.user.id, revocation_reason: body.reason!.trim(), trigger_kind: body.action === "disable" ? "account_disabled" : "risk_detected", disable_account: body.action === "disable" });
  if (error) return NextResponse.json({ error: error.message }, { status: 400 });
  return NextResponse.json({ sessionsRevoked: data, accountDisabled: body.action === "disable" });
}
