"use client";
import { useState } from "react";
import { useRouter } from "next/navigation";

export function UserAccessControls({ userId }: { userId: string }) {
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  async function run(action: "disable" | "revoke_sessions") {
    const reason = window.prompt(action === "disable" ? "Motivo para desactivar la cuenta y cerrar todas sus sesiones:" : "Motivo de seguridad para cerrar todas sus sesiones:");
    if (!reason) return;
    setBusy(true); setError("");
    const response = await fetch("/api/admin/users", { method: "PATCH", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ userId, reason, action }) });
    const result = await response.json().catch(() => ({}));
    setBusy(false);
    if (!response.ok) { setError(result.error ?? "No se pudo aplicar la medida."); return; }
    window.alert(`${result.sessionsRevoked ?? 0} sesión(es) revocada(s).`);
    router.refresh();
  }
  return <div className="row-actions"><button className="button secondary" disabled={busy} onClick={() => run("revoke_sessions")}>Cerrar sesiones</button><button className="button danger" disabled={busy} onClick={() => run("disable")}>Desactivar</button>{error && <small className="login-error">{error}</small>}</div>;
}
