import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import { destinationForRoles, isMethodAllowedForRoles } from "@/lib/auth";
import { getAppOrigin } from "@/lib/app-url";

export async function GET(request: Request) {
  const origin = getAppOrigin(request);
  const cookieStore = await cookies();
  const trustedMethod = cookieStore.get("auth_method")?.value;
  const supabase = await createServerSupabaseClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.redirect(new URL("/?error=session_required", origin));
  const { data: roles } = await supabase.from("user_roles").select("role").eq("user_id", user.id);
  const roleNames = roles?.map((item)=>item.role) ?? [];
  const provider = trustedMethod === "google"
    ? "google"
    : typeof user.app_metadata.provider === "string" ? user.app_metadata.provider : undefined;
  if (!roleNames.length || !isMethodAllowedForRoles(provider, roleNames)) {
    await supabase.auth.signOut();
    const response = NextResponse.redirect(new URL("/?error=unauthorized", origin));
    response.cookies.delete("auth_method");
    return response;
  }
  const requiresMfa = roleNames.some((role) => ["psychologist", "psychology_coordinator", "director", "school_admin", "technical_admin"].includes(role));
  if (requiresMfa) {
    const { data: assurance } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
    if (assurance?.currentLevel !== "aal2") {
      const response = NextResponse.redirect(new URL("/seguridad/mfa", origin));
      response.cookies.delete("auth_method");
      return response;
    }
  }
  const response = NextResponse.redirect(new URL(destinationForRoles(roleNames), origin));
  response.cookies.delete("auth_method");
  return response;
}
