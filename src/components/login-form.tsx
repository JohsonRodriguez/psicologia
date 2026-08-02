"use client";

import { useState } from "react";
import { createBrowserSupabaseClient } from "@/lib/supabase/client";

const messages: Record<string, string> = {
  session_required: "Inicia sesión para continuar.",
  oauth_failed: "No se pudo completar el acceso con Google.",
  unauthorized: "Tu cuenta no está autorizada por el colegio.",
};

export function LoginForm({ initialError }: { initialError?: string }) {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState(initialError ? messages[initialError] ?? initialError : "");
  const [loading, setLoading] = useState(false);

  async function googleLogin() {
    setLoading(true); setError("");
    const supabase = createBrowserSupabaseClient();
    const { error: authError } = await supabase.auth.signInWithOAuth({
      provider: "google",
      options: {
        redirectTo: `${window.location.origin}/auth/callback`,
        queryParams: { hd: "byron.edu.pe", prompt: "select_account" },
      },
    });
    if (authError) { setError("Google institucional aún no está disponible. Contacta al administrador."); setLoading(false); }
  }

  async function passwordLogin(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault(); setLoading(true); setError("");
    const supabase = createBrowserSupabaseClient();
    const { error: authError } = await supabase.auth.signInWithPassword({ email, password });
    if (authError) { setError("Correo o contraseña incorrectos."); setLoading(false); return; }
    window.location.assign("/auth/continue");
  }

  async function resetPassword() {
    if (!email) { setError("Escribe primero tu correo electrónico."); return; }
    setLoading(true); setError("");
    const supabase = createBrowserSupabaseClient();
    const { error: resetError } = await supabase.auth.resetPasswordForEmail(email, { redirectTo: `${window.location.origin}/auth/update-password` });
    setLoading(false);
    setError(resetError ? "No se pudo enviar el correo de recuperación." : "Revisa tu correo para recuperar el acceso.");
  }

  return <div className="login-card">
    <p className="welcome">Bienvenido</p><h2>Ingresa a tu cuenta</h2>
    <p>Psicólogos y docentes utilizan su cuenta institucional. Administradores y familias usan el acceso registrado por el colegio.</p>
    {error && <div className="login-error" role="alert">{error}</div>}
    <button className="google-button" onClick={googleLogin} disabled={loading}><span className="google-g">G</span> Continuar con Google institucional</button>
    <p className="method-hint">Exclusivo para Psicología y docentes</p>
    <div className="or"><span/>o<span/></div>
    <form className="password-login" onSubmit={passwordLogin}>
      <p className="password-title">Acceso para administradores y familias</p>
      <label>Correo electrónico<input type="email" autoComplete="email" required value={email} onChange={(e)=>setEmail(e.target.value)} placeholder="correo@ejemplo.com"/></label>
      <label>Contraseña<input type="password" autoComplete="current-password" required minLength={8} value={password} onChange={(e)=>setPassword(e.target.value)} placeholder="••••••••••••"/></label>
      <button type="button" className="forgot-button" onClick={resetPassword}>¿Olvidaste tu contraseña?</button>
      <button className="button primary login-submit" disabled={loading}>{loading ? "Verificando…" : "Ingresar"}</button>
    </form>
    <div className="secure-note">Tu perfil y permisos son asignados por el colegio. No existe autorregistro público.</div>
  </div>;
}
