"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";

type Student = { id: string; name: string; grade: string };
type Participant = { id: string; display_label: string; participant_type: string; attendance_status: string };
type Appointment = {
  id: string;
  starts_at: string;
  ends_at: string;
  appointment_type: string;
  location: string;
  status: string;
  student: { first_name: string; last_name: string };
  appointment_participants: Participant[];
};
type AvailabilityBlock = {
  id: string;
  starts_at: string;
  ends_at: string;
  block_type: string;
  title: string;
};

const dateTime = new Intl.DateTimeFormat("es-PE", { dateStyle: "medium", timeStyle: "short" });

export function AppointmentManager({ students, appointments, blocks }: {
  students: Student[];
  appointments: Appointment[];
  blocks: AvailabilityBlock[];
}) {
  const router = useRouter();
  const [dialog, setDialog] = useState<"appointment" | "block" | null>(null);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [loading, setLoading] = useState(false);

  async function createAppointment(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setLoading(true);
    setError("");
    const form = new FormData(event.currentTarget);
    const start = new Date(String(form.get("startsAt")));
    const end = new Date(start.getTime() + Number(form.get("duration")) * 60_000);
    const response = await fetch("/api/appointments", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        studentId: form.get("studentId"),
        startsAt: start.toISOString(),
        endsAt: end.toISOString(),
        type: form.get("type"),
        location: form.get("location"),
        objective: form.get("objective"),
        participants: form.get("participants"),
      }),
    });
    const result = await response.json().catch(() => ({}));
    setLoading(false);
    if (!response.ok) return setError(result.error ?? "No se pudo crear la cita.");
    setSuccess(result.warning ?? "Cita, estudiante y participantes registrados con auditoría.");
    setDialog(null);
    router.refresh();
  }

  async function createBlock(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setLoading(true);
    setError("");
    const form = new FormData(event.currentTarget);
    const response = await fetch("/api/availability", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ startsAt: form.get("startsAt"), endsAt: form.get("endsAt"), type: form.get("type"), title: form.get("title") }),
    });
    const result = await response.json().catch(() => ({}));
    setLoading(false);
    if (!response.ok) return setError(result.error ?? "No se pudo bloquear el horario.");
    setSuccess("Disponibilidad actualizada y auditada.");
    setDialog(null);
    router.refresh();
  }

  async function removeBlock(id: string) {
    const reason = window.prompt("Motivo para liberar el horario:") ?? "";
    if (reason.trim().length < 5) return;
    const response = await fetch("/api/availability", { method: "DELETE", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ id, reason }) });
    const result = await response.json().catch(() => ({}));
    if (!response.ok) return setError(result.error ?? "No se pudo liberar el horario.");
    setSuccess("Horario liberado con trazabilidad.");
    router.refresh();
  }

  async function changeStatus(id: string, value: string) {
    const reason = ["cancelled", "no_show"].includes(value) ? window.prompt("Motivo:") ?? "" : "";
    if (["cancelled", "no_show"].includes(value) && reason.trim().length < 5) return;
    const response = await fetch(`/api/appointments/${id}`, { method: "PATCH", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ status: value, reason }) });
    const result = await response.json().catch(() => ({}));
    if (!response.ok) return setError(result.error ?? "No se pudo actualizar.");
    setSuccess("Estado de la cita actualizado.");
    router.refresh();
  }

  async function reschedule(id: string) {
    const date = window.prompt("Nueva fecha y hora (AAAA-MM-DDTHH:mm):");
    if (!date) return;
    const duration = Number(window.prompt("Duración en minutos:", "45"));
    const reason = window.prompt("Motivo de reprogramación:") ?? "";
    const start = new Date(date);
    const end = new Date(start.getTime() + duration * 60_000);
    if (!Number.isFinite(duration) || duration < 15 || reason.trim().length < 5 || Number.isNaN(start.getTime())) return setError("Fecha, duración o motivo inválido.");
    const response = await fetch(`/api/appointments/${id}`, { method: "PATCH", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ startsAt: start.toISOString(), endsAt: end.toISOString(), reason }) });
    const result = await response.json().catch(() => ({}));
    if (!response.ok) return setError(result.error ?? "No se pudo reprogramar.");
    setSuccess("Cita y participantes reprogramados conservando el historial.");
    router.refresh();
  }

  return <>
    {error && <div className="login-error" role="alert">{error}</div>}
    {success && <div className="success-message" role="status">{success}</div>}
    <div className="page-actions">
      <button className="button secondary" onClick={() => setDialog("block")}>Gestionar disponibilidad</button>
      <button className="button primary" onClick={() => setDialog("appointment")}>＋ Nueva cita</button>
    </div>

    {dialog === "appointment" && <div className="modal-backdrop"><form className="modal" onSubmit={createAppointment}>
      <h2>Nueva cita</h2>
      <label>Estudiante<select name="studentId" required><option value="">Selecciona</option>{students.map((student) => <option value={student.id} key={student.id}>{student.name} — {student.grade}</option>)}</select></label>
      <div className="form-grid"><label>Fecha y hora<input name="startsAt" type="datetime-local" required /></label><label>Duración<select name="duration"><option value="30">30 min</option><option value="45">45 min</option><option value="60">60 min</option></select></label></div>
      <label>Tipo<select name="type"><option>Seguimiento individual</option><option>Entrevista familiar</option><option>Evaluación</option><option>Coordinación</option></select></label>
      <label>Ubicación<input name="location" required defaultValue="Consultorio de Psicología" /></label>
      <label>Participantes adicionales<input name="participants" maxLength={600} placeholder="Madre, tutor, docente (separados por comas)" /><span className="field-note">El estudiante se agrega automáticamente. No incluyas el motivo clínico.</span></label>
      <label>Objetivo interno<textarea name="objective" maxLength={1000} /></label>
      <div className="form-actions"><button type="button" className="button secondary" onClick={() => setDialog(null)}>Cancelar</button><button className="button primary" disabled={loading}>Guardar</button></div>
    </form></div>}

    {dialog === "block" && <div className="modal-backdrop"><form className="modal" onSubmit={createBlock}>
      <h2>Bloquear disponibilidad</h2>
      <div className="form-grid"><label>Desde<input name="startsAt" type="datetime-local" required /></label><label>Hasta<input name="endsAt" type="datetime-local" required /></label></div>
      <label>Tipo<select name="type"><option value="administrative">Trabajo administrativo</option><option value="meeting">Reunión</option><option value="leave">Ausencia</option><option value="unavailable">No disponible</option></select></label>
      <label>Descripción no clínica<input name="title" minLength={3} maxLength={120} required placeholder="Informes y registros" /></label>
      <div className="form-actions"><button type="button" className="button secondary" onClick={() => setDialog(null)}>Cancelar</button><button className="button primary" disabled={loading}>Bloquear horario</button></div>
    </form></div>}

    <section className="card">
      <div className="card-heading"><h2>Bloqueos de disponibilidad</h2><span className="badge">{blocks.length}</span></div>
      {blocks.map((block) => <article className="agenda-row" key={block.id}><div><b>{block.title}</b><small>{dateTime.format(new Date(block.starts_at))} – {dateTime.format(new Date(block.ends_at))} · {block.block_type}</small></div><button className="button secondary" onClick={() => removeBlock(block.id)}>Liberar</button></article>)}
      {!blocks.length && <p>Sin bloqueos futuros.</p>}
    </section>

    <section className="calendar-card"><div className="calendar-toolbar"><strong>Próximas citas</strong><span /><b>{appointments.length} registradas</b></div><div className="table-wrap"><table><thead><tr><th>Fecha</th><th>Estudiante</th><th>Participantes</th><th>Tipo</th><th>Lugar</th><th>Estado</th><th>Acciones</th></tr></thead><tbody>{appointments.map((appointment) => <tr key={appointment.id}>
      <td>{dateTime.format(new Date(appointment.starts_at))}</td>
      <td>{appointment.student.first_name} {appointment.student.last_name}</td>
      <td>{appointment.appointment_participants?.map((participant) => participant.display_label).join(", ") || "Estudiante"}</td>
      <td>{appointment.appointment_type}</td><td>{appointment.location}</td><td><span className="badge">{appointment.status}</span></td>
      <td><div className="form-actions"><select value={appointment.status} disabled={["cancelled", "completed", "rescheduled"].includes(appointment.status)} onChange={(event) => changeStatus(appointment.id, event.target.value)}><option value="scheduled">Programada</option><option value="confirmed">Confirmada</option><option value="completed">Completada</option><option value="no_show">No asistió</option><option value="cancelled">Cancelada</option><option value="rescheduled">Reprogramada</option></select>{["scheduled", "confirmed"].includes(appointment.status) && <button className="button secondary" onClick={() => reschedule(appointment.id)}>Reprogramar</button>}</div></td>
    </tr>)}</tbody></table></div>{!appointments.length && <div className="empty-state">No hay citas registradas.</div>}</section>
  </>;
}
