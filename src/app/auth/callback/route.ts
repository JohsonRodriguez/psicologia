import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import { getAppOrigin } from "@/lib/app-url";

export async function GET(request: Request) {
  const url = new URL(request.url);
  const origin = getAppOrigin(request);
  const code = url.searchParams.get("code");
  if (!code) return NextResponse.redirect(new URL("/?error=oauth_failed", origin));
  const supabase = await createServerSupabaseClient();
  const { error } = await supabase.auth.exchangeCodeForSession(code);
  const response = NextResponse.redirect(new URL(error ? "/?error=oauth_failed" : "/auth/continue", origin));

  if (!error) {
    response.cookies.set("auth_method", "google", {
      httpOnly: true,
      secure: true,
      sameSite: "lax",
      maxAge: 60,
      path: "/auth/continue",
    });
  }

  return response;
}
