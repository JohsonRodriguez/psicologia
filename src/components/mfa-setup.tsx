"use client";

import Image from "next/image";
import { useEffect, useState } from "react";
import { createBrowserSupabaseClient } from "@/lib/supabase/client";

export function MfaSetup({ destination }: { destination: string }) {
  const [factorId, setFactorId] = useState("");
  const [qr, setQr] = useState("");
  const [secret, setSecret] = useState("");
  const [code, setCode] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    void (async () => {
      const supabase = createBrowserSupabaseClient();
      const { data, error: listError } = await supabase.auth.mfa.listFactors();
      if (listError) {
        setError(listError.message);
        setLoading(false);
        return;
      }

      const existing = data?.totp.find((factor) => factor.status === "verified");
      if (existing) {
        setFactorId(existing.id);
        setLoading(false);
        return;
      }

      for (const factor of data?.totp ?? []) {
        await supabase.auth.mfa.unenroll({ factorId: factor.id });
      }

      const { data: enrolled, error: enrollError } = await supabase.auth.mfa.enroll({
        factorType: "totp",
        friendlyName: "Bienestar Estudiantil",
      });
      if (enrollError || !enrolled) {
        setError(enrollError?.message ?? "No se pudo iniciar MFA.");
        setLoading(false);
        return;
      }
      setFactorId(enrolled.id);
      setQr(enrolled.totp.qr_code);
      setSecret(enrolled.totp.secret);
      setLoading(false);
    })();
  }, []);

  async function verify(event: React.FormEvent) {
    event.preventDefault();
    setError("");
    const supabase = createBrowserSupabaseClient();
    const { data: challenge, error: challengeError } = await supabase.auth.mfa.challenge({ factorId });
    if (challengeError || !challenge) {
      setError(challengeError?.message ?? "No se pudo crear el desafío.");
      return;
    }
    const { error: verifyError } = await supabase.auth.mfa.verify({
      factorId,
      challengeId: challenge.id,
      code,
    });
    if (verifyError) {
      setError("Código incorrecto o vencido.");
      return;
    }
    window.location.assign(destination);
  }

  return (
    <form className="login-card" onSubmit={verify}>
      <p className="welcome">Seguridad obligatoria</p>
      <h2>Verificación en dos pasos</h2>
      <p>Usa una aplicación autenticadora. Este control protege información sensible del colegio.</p>
      {error && <div className="login-error">{error}</div>}
      {loading ? <p>Preparando autenticación…</p> : (
        <>
          {qr && (
            <>
              <Image src={qr} alt="Código QR para aplicación autenticadora" width={240} height={240} unoptimized />
              <p>Clave manual: <code>{secret}</code></p>
            </>
          )}
          <label>
            Código de 6 dígitos
            <input inputMode="numeric" pattern="[0-9]{6}" maxLength={6} value={code} onChange={(event) => setCode(event.target.value)} required autoFocus />
          </label>
          <button className="button primary">Verificar y continuar</button>
        </>
      )}
    </form>
  );
}
