import { redirect } from "next/navigation";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import type { Role } from "@/lib/authorization";
import { isMethodAllowedForRoles } from "@/lib/authorization";

export async function getCurrentIdentity() {
  const supabase = await createServerSupabaseClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return null;

  const { data: sessionIsActive, error: sessionCheckError } = await supabase
    .rpc("current_session_is_active");
  if (sessionCheckError || sessionIsActive !== true) {
    await supabase.auth.signOut({ scope: "local" });
    return null;
  }

  const { data: roles } = await supabase
    .from("user_roles")
    .select("role")
    .eq("user_id", user.id);

  return { user, roles: (roles ?? []).map((item) => item.role as Role | "psychology_coordinator") };
}

export async function requireAnyRole(allowed: readonly string[]) {
  const identity = await getCurrentIdentity();
  if (!identity) redirect("/?error=session_required");
  if (!identity.roles.some((role) => allowed.includes(role))) redirect("/sin-acceso");
  return identity;
}

export function destinationForRoles(roles: readonly string[]) {
  if (roles.includes("psychologist") || roles.includes("psychology_coordinator")) return "/psicologia";
  if (roles.includes("teacher")) return "/docente";
  if (roles.includes("guardian")) return "/familia";
  if (roles.includes("school_admin") || roles.includes("technical_admin")) return "/administracion";
  if (roles.includes("director")) return "/psicologia/reportes";
  return "/sin-acceso";
}

export { isMethodAllowedForRoles };
