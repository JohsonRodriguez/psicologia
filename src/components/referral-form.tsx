"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import type { StudentEnrollment } from "@/lib/referrals";
import { fullName } from "@/lib/referrals";
import { Icon } from "./icons";

export function ReferralForm({ enrollments }: { enrollments: StudentEnrollment[] }) {
  const router = useRouter();
  const [submitted, setSubmitted] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  async function submit(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setLoading(true);
    setError("");
    const form = new FormData(event.currentTarget);
    const response = await fetch("/api/referrals", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ enrollmentId: form.get("enrollmentId"), observedReason: form.get("observedReason"), frequency: form.get("frequency"), observedImpact: form.get("observedImpact"), previousActions: form.get("previousActions") }) });
    const result = await response.json().catch(() => ({}));
    if (!response.ok) { setError(result.error ?? "No se pudo enviar la derivación."); setLoading(false); return; }
    setSubmitted(true);
    window.setTimeout(() => { router.push("/docente"); router.refresh(); }, 900);
  }

  return <form className="referral-form" onSubmit={submit}>
    {submitted && <div className="success-message" role="status"><Icon name="shield"/> Derivación enviada. Psicología ha recibido la solicitud.</div>}
    {error && <div className="login-error" role="alert">{error}</div>}
    <fieldset><legend>1. Estudiante</legend><label>Estudiante asignado<select name="enrollmentId" required defaultValue=""><option value="" disabled>Selecciona un estudiante</option>{enrollments.map(({ id, student, grade, section })=><option key={id} value={id}>{fullName(student)} — {grade} {section}</option>)}</select></label><p className="field-note"><Icon name="lock" size={16}/> Solo aparecen estudiantes de tus asignaciones vigentes.</p>{!enrollments.length && <p className="empty-state">No tienes estudiantes asignados. Solicita al administrador que configure tu grado y sección.</p>}</fieldset>
    <fieldset><legend>2. Observación objetiva</legend><label>¿Qué observaste?<textarea name="observedReason" required minLength={20} maxLength={2000} placeholder="Describe hechos observables, cuándo comenzaron y con qué frecuencia ocurren…"/></label><div className="form-grid"><label>Frecuencia<select name="frequency" required defaultValue="Semanal"><option>Una vez</option><option>Semanal</option><option>Varias veces por semana</option><option>Diaria</option></select></label><label>Impacto observado<select name="observedImpact" required defaultValue="Académico"><option>Académico</option><option>Social</option><option>Convivencia</option><option>Asistencia</option></select></label></div></fieldset>
    <fieldset><legend>3. Acciones previas</legend><label>Estrategias aplicadas<textarea name="previousActions" maxLength={600} placeholder="Describe brevemente qué acciones pedagógicas se intentaron y su resultado…"/></label></fieldset>
    <div className="form-warning"><Icon name="shield"/><p><strong>Recuerda:</strong> una derivación no constituye un diagnóstico y no abre automáticamente un expediente. En una emergencia, utiliza los canales oficiales del colegio.</p></div>
    <div className="form-actions"><button type="button" className="button secondary" onClick={()=>router.back()}>Cancelar</button><button className="button primary" type="submit" disabled={loading || !enrollments.length}>{loading ? "Enviando…" : "Enviar derivación"}</button></div>
  </form>;
}
