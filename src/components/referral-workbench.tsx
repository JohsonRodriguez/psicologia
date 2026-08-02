"use client";

import { useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import type { ReferralItem } from "@/lib/referrals";
import { ageFromBirthDate, fullName, initials, priorityLabels, referralStatusLabels } from "@/lib/referrals";
import { Badge } from "./app-shell";

export function ReferralWorkbench({ referrals }: { referrals: ReferralItem[] }) {
  const router = useRouter();
  const [items, setItems] = useState(referrals);
  const [selectedId, setSelectedId] = useState(referrals[0]?.id ?? "");
  const [query, setQuery] = useState("");
  const [priority, setPriority] = useState("");
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [closureReason, setClosureReason] = useState("");
  const [openingReason, setOpeningReason] = useState("");

  const filtered = useMemo(() => items.filter((item) => {
    const matchesQuery = fullName(item.student).toLowerCase().includes(query.toLowerCase()) || item.observed_reason.toLowerCase().includes(query.toLowerCase());
    return matchesQuery && (!priority || item.priority === priority);
  }), [items, query, priority]);
  const referral = items.find(({ id }) => id === selectedId) ?? filtered[0];

  async function updateStatus(status: string) {
    if (!referral) return;
    setLoading(true); setError(""); setSuccess("");
    const response = await fetch(`/api/referrals/${referral.id}`, { method: "PATCH", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ status, closureReason }) });
    const result = await response.json().catch(() => ({}));
    setLoading(false);
    if (!response.ok) { setError(result.error ?? "No se pudo actualizar."); return; }
    const updatedStatus = result.status ?? status;
    setItems((current)=>current.map((item)=>item.id === referral.id ? { ...item, status: updatedStatus } : item));
    setSuccess(`Derivación actualizada: ${referralStatusLabels[updatedStatus] ?? updatedStatus}.`);
    setClosureReason(""); router.refresh();
  }

  async function convertToCase() {
    if (!referral) return;
    setLoading(true); setError(""); setSuccess("");
    const response = await fetch("/api/cases", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ referralId: referral.id, openingReason }) });
    const result = await response.json().catch(() => ({}));
    setLoading(false);
    if (!response.ok) { setError(result.error ?? "No se pudo abrir el caso."); return; }
    router.push(`/psicologia/casos/${result.caseId}`);
  }

  if (!referrals.length) return <section className="card empty-state"><h2>No hay derivaciones visibles</h2><p>Las solicitudes enviadas por docentes aparecerán aquí según tu alcance académico.</p></section>;

  return <div className="workbench">
    <section className="card">
      <div className="list-tools"><input aria-label="Buscar derivación" placeholder="Buscar estudiante o motivo" value={query} onChange={(event)=>setQuery(event.target.value)}/><select aria-label="Filtrar por prioridad" value={priority} onChange={(event)=>setPriority(event.target.value)}><option value="">Todas las prioridades</option><option value="high">Alta</option><option value="medium">Media</option><option value="low">Baja</option></select></div>
      <div className="referral-list">{filtered.map((item)=><button className={referral?.id===item.id ? "selected" : ""} onClick={()=>{ setSelectedId(item.id); setSuccess(""); setError(""); }} key={item.id}><span className="avatar">{initials(item.student)}</span><span><strong>{fullName(item.student)}</strong><small>{item.observed_reason}</small></span><Badge tone={item.priority === "high" ? "red" : item.priority === "medium" ? "amber" : "green"}>{priorityLabels[item.priority]}</Badge><Badge>{referralStatusLabels[item.status] ?? item.status}</Badge></button>)}</div>
    </section>
    {referral && <section className="card referral-detail">
      <div className="student-heading"><span className="avatar large">{initials(referral.student)}</span><div><h2>{fullName(referral.student)}</h2><p>{referral.enrollment.grade} {referral.enrollment.section} · {ageFromBirthDate(referral.student.birth_date) ?? "—"} años · Código {referral.student.permanent_code}</p></div><Badge>{referralStatusLabels[referral.status] ?? referral.status}</Badge><Badge tone={referral.priority === "high" ? "red" : "amber"}>Prioridad {priorityLabels[referral.priority].toLowerCase()}</Badge></div>
      <div className="status-flow"><b>Recibida</b><span>→</span><span>En revisión</span><span>→</span><span>Evaluación</span><span>→</span><span>Resolución</span></div>
      <div className="detail-section"><h3>Motivo observado</h3><p>{referral.observed_reason}</p></div>
      <div className="detail-section"><h3>Información del docente</h3><dl><div><dt>Frecuencia</dt><dd>{referral.frequency}</dd></div><div><dt>Impacto</dt><dd>{referral.observed_impact}</dd></div><div><dt>Acciones previas</dt><dd>{referral.previous_actions || "No registradas"}</dd></div></dl></div>
      <div className="detail-section"><h3>Acciones</h3>{error && <div className="login-error" role="alert">{error}</div>}{success && <div className="success-message" role="status">{success}</div>}<div className="quick-actions"><button className="button primary" disabled={loading || referral.status === "under_assessment"} onClick={()=>updateStatus("under_assessment")}>{referral.status === "under_assessment" ? "En evaluación" : "Aceptar y evaluar"}</button><button className="button secondary" disabled={loading || referral.status === "information_requested"} onClick={()=>updateStatus("information_requested")}>{referral.status === "information_requested" ? "Información solicitada" : "Solicitar información"}</button></div><label>Fundamento para abrir expediente<textarea value={openingReason} onChange={(event)=>setOpeningReason(event.target.value)} minLength={20} maxLength={1000} placeholder="Explica por qué se requiere evaluación y seguimiento clínico"/></label><button className="button primary" disabled={loading || openingReason.trim().length < 20 || referral.status === "converted_to_case"} onClick={convertToCase}>Confirmar y abrir caso</button><label>Motivo para cerrar<textarea value={closureReason} onChange={(event)=>setClosureReason(event.target.value)} minLength={10} maxLength={500} placeholder="Obligatorio solo para cerrar la solicitud"/></label><button className="button danger" disabled={loading || closureReason.trim().length < 10} onClick={()=>updateStatus("closed")}>Cerrar derivación</button><p className="field-note">Abrir un caso exige fundamento, crea un responsable clínico y registra auditoría.</p></div>
    </section>}
  </div>;
}
